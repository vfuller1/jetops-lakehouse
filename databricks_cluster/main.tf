terraform {
  required_version = ">= 1.0.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.0.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-jetops-tfstate-rebuild"
    storage_account_name = "stjetopstf9260b4e3"
    container_name       = "tfstate"
    key                  = "databricks-cluster.tfstate"
    # The state account has shared-key access disabled, so authenticate with Entra ID.
    use_azuread_auth = true
  }
}

# Auth is auto-detected from the az CLI login. CI also sets DATABRICKS_HOST (looked up from the
# workspace resource) and DATABRICKS_AZURE_RESOURCE_ID.
provider "databricks" {}

data "databricks_current_user" "me" {}

locals {
  cluster_user = coalesce(var.cluster_single_user_name, data.databricks_current_user.me.user_name)
}

resource "databricks_directory" "herbalife_workspace" {
  path = "/Shared/Herbalife"
}

resource "databricks_secret_scope" "herbalife_storage" {
  name                     = var.herbalife_databricks_secret_scope
  initial_manage_principal = "users"
}

resource "databricks_secret" "raw_sas_token" {
  scope        = databricks_secret_scope.herbalife_storage.name
  key          = var.herbalife_raw_sas_secret_key
  string_value = var.herbalife_raw_sas_token
}

# The bronze/silver/gold notebooks default to account-key auth against this secret.
resource "databricks_secret" "storage_account_key" {
  scope        = databricks_secret_scope.herbalife_storage.name
  key          = var.herbalife_storage_account_key_secret_key
  string_value = var.herbalife_storage_account_key
}

resource "databricks_cluster" "herbalife_single_node" {
  cluster_name                 = "herbalife-single-node"
  spark_version                = "16.4.x-scala2.12"
  node_type_id                 = var.herbalife_cluster_node_type
  autotermination_minutes      = 30
  driver_node_type_id          = var.herbalife_cluster_node_type
  runtime_engine               = "STANDARD"
  is_single_node               = true
  kind                         = "CLASSIC_PREVIEW"
  data_security_mode           = "SINGLE_USER"
  single_user_name             = local.cluster_user
  enable_elastic_disk          = true
  enable_local_disk_encryption = false

  lifecycle {
    # Keep the creator as the cluster's single user, so a CI run under the service principal
    # doesn't take the cluster away from the person running the demo. Databricks also adds the
    # single-node spark_conf/custom_tags itself because of is_single_node.
    ignore_changes = [single_user_name, spark_conf, custom_tags]
  }
}

resource "databricks_notebook" "configure_sas_access" {
  source = "${path.module}/../app/configure_sas_access.ipynb"
  path   = "${databricks_directory.herbalife_workspace.path}/configure_sas_access"
}

resource "databricks_job" "configure_sas_access" {
  name = "Herbalife Configure SAS Access"

  # A single-user cluster only runs work as its assigned user.
  dynamic "run_as" {
    for_each = var.cluster_single_user_name == null ? [] : [var.cluster_single_user_name]
    content {
      user_name = run_as.value
    }
  }

  task {
    task_key            = "configure-sas-access"
    existing_cluster_id = databricks_cluster.herbalife_single_node.id

    notebook_task {
      notebook_path = databricks_notebook.configure_sas_access.path
      source        = "WORKSPACE"
    }
  }
}

locals {
  maintenance_notebooks = [
    "bronze_maintenance_events",
    "silver_maintenance_events",
    "gold_maintenance_kpis",
    "gold_kpi_inspection",
  ]
}

resource "databricks_notebook" "maintenance" {
  for_each = toset(local.maintenance_notebooks)
  source   = "${path.module}/../app/${each.key}.ipynb"
  path     = "${databricks_directory.herbalife_workspace.path}/${each.key}"
}

# Run on demand (no schedule) so the cluster can auto-terminate between demos.
resource "databricks_job" "maintenance_chain" {
  name                = "jetops-maintenance-notebook-chain"
  max_concurrent_runs = 1

  dynamic "run_as" {
    for_each = var.cluster_single_user_name == null ? [] : [var.cluster_single_user_name]
    content {
      user_name = run_as.value
    }
  }

  # The Jobs API returns tasks sorted by task_key; declare them in that order to avoid a perpetual diff.
  # The run order still comes from depends_on, which follows local.maintenance_notebooks.
  dynamic "task" {
    for_each = sort(local.maintenance_notebooks)
    content {
      task_key            = task.value
      existing_cluster_id = databricks_cluster.herbalife_single_node.id

      dynamic "depends_on" {
        for_each = index(local.maintenance_notebooks, task.value) == 0 ? [] : [local.maintenance_notebooks[index(local.maintenance_notebooks, task.value) - 1]]
        content {
          task_key = depends_on.value
        }
      }

      notebook_task {
        notebook_path = databricks_notebook.maintenance[task.value].path
        source        = "WORKSPACE"
      }
    }
  }
}

output "herbalife_maintenance_job_id" {
  value = databricks_job.maintenance_chain.id
}

output "herbalife_maintenance_job_url" {
  value = databricks_job.maintenance_chain.url
}

output "herbalife_databricks_cluster_id" {
  value = databricks_cluster.herbalife_single_node.id
}

output "herbalife_databricks_notebook_path" {
  value = databricks_notebook.configure_sas_access.path
}

output "herbalife_databricks_job_url" {
  value = databricks_job.configure_sas_access.url
}

output "herbalife_databricks_secret_scope" {
  value = databricks_secret_scope.herbalife_storage.name
}

# CI compares this with the current workspace URL to spot a recreated workspace.
data "databricks_current_config" "this" {}

output "databricks_workspace_host" {
  value = data.databricks_current_config.this.host
}