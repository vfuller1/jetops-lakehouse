variable "herbalife_databricks_secret_scope" {
  description = "Databricks secret scope name for Herbalife storage access."
  type        = string
  default     = "herbalife-storage"
}

variable "herbalife_raw_sas_secret_key" {
  description = "Secret key name that stores the raw container SAS token."
  type        = string
  default     = "raw-sas-token"
}

variable "herbalife_raw_sas_token" {
  description = "SAS token for the Herbalife raw container. Supply this via TF_VAR_herbalife_raw_sas_token or a CI secret."
  type        = string
  sensitive   = true
}

variable "herbalife_storage_account_key_secret_key" {
  description = "Secret key name that stores the lakehouse storage account key."
  type        = string
  default     = "storage-account-key"
}

variable "herbalife_storage_account_key" {
  description = "Access key for the lakehouse storage account. Supply this via TF_VAR_herbalife_storage_account_key or a CI secret."
  type        = string
  sensitive   = true
}

variable "cluster_single_user_name" {
  description = "Databricks user the single-user cluster (and the jobs' run_as) is assigned to. Null = whoever runs Terraform. CI sets it from the DATABRICKS_DEMO_USER repo variable so a workspace rebuilt by the service principal still belongs to the person running the demo."
  type        = string
  default     = null
}

variable "herbalife_cluster_node_type" {
  description = "VM size for the single-node cluster. 4 vCPUs fits a new subscription's default quota alongside AKS; D4s_v3 hit capacity stockouts in eastus2."
  type        = string
  default     = "Standard_D4ads_v6"
}