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

# Auth is auto-detected: CI sets DATABRICKS_TOKEN (PAT); Cloud Shell falls back to the az CLI login.
provider "databricks" {}

data "databricks_current_user" "me" {}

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
  single_user_name             = data.databricks_current_user.me.user_name
  enable_elastic_disk          = true
  enable_local_disk_encryption = false
}

resource "databricks_notebook" "configure_sas_access" {
  source = "${path.module}/../app/configure_sas_access.ipynb"
  path   = "${databricks_directory.herbalife_workspace.path}/configure_sas_access"
}

resource "databricks_job" "configure_sas_access" {
  name = "Herbalife Configure SAS Access"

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

  dynamic "task" {
    for_each = local.maintenance_notebooks
    content {
      task_key            = task.value
      existing_cluster_id = databricks_cluster.herbalife_single_node.id

      dynamic "depends_on" {
        for_each = task.key == 0 ? [] : [local.maintenance_notebooks[task.key - 1]]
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