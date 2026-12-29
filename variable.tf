variable "resource_group_name" {
  description = "The name of the resource group for Aviator Core"
  type        = string
  default     = "rg-aviator-core-prod"
}

variable "location" {
  description = "The Azure region to deploy the Aviator Core foundation"
  type        = string
  default     = "eastus2"
}

variable "sql_location" {
  description = "Region for the Azure SQL server. Kept separate from var.location because SQL provisioning is restricted in eastus2 for this subscription."
  type        = string
  default     = "centralus"
}

# UPDATED: Matches the Tenant ID from your portal screenshot
variable "tenant_id" {
  description = "The Azure Tenant ID for Entra ID authentication"
  type        = string
  default     = "5ef08eb8-8ed2-49b3-8eb2-46fba1215518"
}

variable "sql_entra_admin_object_id" {
  description = "Entra object ID of the SQL server admin (must match login_username in database_SQL.tf). Pinned so CI, which runs as a service principal, doesn't take over the admin role. Set to null to use the identity running Terraform."
  type        = string
  default     = "7fd6cca4-0001-4c96-ad5d-781f8a336d56"
}

variable "monthly_budget_usd" {
  description = "Monthly cost budget for the subscription. Owners get email alerts at 80% and 100% (actual) and 100% (forecast)."
  type        = number
  default     = 150
}

variable "budget_alert_emails" {
  description = "Extra email addresses for budget alerts, on top of the subscription Owners."
  type        = list(string)
  default     = []
}

variable "app_dns_label" {
  description = "DNS label for the reserved app IP: <label>.<region>.cloudapp.azure.com. Must be unique in the region."
  type        = string
  default     = "jetops-gold-9260b4e3"
}

variable "aks_cluster_name" {
  description = "The name of the Aviator Core AKS cluster"
  type        = string
  default     = "aks-aviator-core"
}

variable "hub_vnet_name" {
  description = "Name of the hub virtual network"
  type        = string
  default     = "vnet-hub-aviator"
}

variable "spoke_vnet_name" {
  description = "Name of the spoke virtual network for workloads"
  type        = string
  default     = "vnet-spoke-aviator"
}

variable "sql_admin_password" {
  description = "The password for the SQL Server admin"
  type        = string
  sensitive   = true
}

# Herbalife Lakehouse Dev Environment Variables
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

variable "enable_herbalife_storage_role_assignment" {
  description = "Whether Terraform should create the optional Storage Blob Data Contributor assignment for the fixed principal."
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
