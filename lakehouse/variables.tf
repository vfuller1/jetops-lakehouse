variable "herbalife_project" {
  description = "Project name for resource naming."
  default     = "herbalife"
}

variable "herbalife_environment" {
  description = "Environment name (dev, prod, etc.)."
  default     = "dev"
}

variable "herbalife_region" {
  description = "Azure region for deployment."
  default     = "eastus2"
}

variable "herbalife_resource_group_name" {
  description = "Resource group name for core resources."
  default     = "rg-herbalife-dev-core"
}

variable "herbalife_storage_account_name" {
  description = "Storage account name (no hyphens, lowercase, 24 chars max)."
  default     = "stherbalifedev001"
}

variable "herbalife_databricks_workspace_name" {
  description = "Databricks workspace name."
  default     = "databricks-herbalife-dev"
}

variable "herbalife_eventhub_namespace_name" {
  description = "Event Hub namespace name."
  default     = "evh-herbalife-dev"
}

variable "herbalife_eventhub_name" {
  description = "Event Hub name."
  default     = "jetops-maintenance-events-dev"
}

variable "herbalife_search_service_name" {
  description = "Azure AI Search service name for maintenance-history RAG."
  default     = "srch-herbalife-dev"
}

variable "herbalife_search_region" {
  description = "Azure region for the AI Search service. Kept separate from herbalife_region since Search capacity availability varies by region independently of the rest of the lakehouse."
  default     = "eastus"
}

variable "enable_herbalife_storage_role_assignment" {
  description = "Whether Terraform should create the optional Storage Blob Data Contributor assignment for the fixed principal."
  type        = bool
  default     = false
}

variable "herbalife_enable_function_app" {
  description = "Create the Event Hub Function App and its Consumption plan. Off because this subscription is currently blocked from creating App Service plans (error 70001)."
  type        = bool
  default     = false
}

variable "demo_state_resource_group_name" {
  description = "Resource group whose demo-state tag (up/down) switches Search, Event Hubs capture and the Databricks workspace on or off."
  type        = string
  default     = "rg-jetops-tfstate-rebuild"
}

variable "keep_databricks_when_down" {
  description = "Keep the Databricks workspace (and its ~$36/mo NAT gateway) while the demo is down, to skip the ~30 min recreate on bring-back."
  type        = bool
  default     = false
}

locals {
  herbalife_common_tags = {
    Project     = var.herbalife_project
    Environment = var.herbalife_environment
    ManagedBy   = "Terraform"
  }
}
