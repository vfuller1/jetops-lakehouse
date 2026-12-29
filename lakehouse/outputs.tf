output "herbalife_storage_account_name" {
  description = "Name of the Herbalife storage account"
  value       = azurerm_storage_account.HL_herbalife_dev.name
}

output "herbalife_storage_account_id" {
  description = "ID of the Herbalife storage account"
  value       = azurerm_storage_account.HL_herbalife_dev.id
}

output "herbalife_log_analytics_workspace_name" {
  description = "Name of the Herbalife Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.HL_herbalife_dev.name
}

output "herbalife_log_analytics_workspace_id" {
  description = "ID of the Herbalife Log Analytics workspace"
  value       = azurerm_log_analytics_workspace.HL_herbalife_dev.id
}

output "herbalife_eventhub_namespace_name" {
  description = "Name of the Herbalife Event Hub namespace"
  value       = azurerm_eventhub_namespace.herbalife_ns.name
}

output "herbalife_eventhub_name" {
  description = "Name of the JetOps maintenance Event Hub"
  value       = azurerm_eventhub.herbalife_hub.name
}

output "herbalife_eventhub_namespace_id" {
  description = "ID of the Herbalife Event Hub namespace"
  value       = azurerm_eventhub_namespace.herbalife_ns.id
}

output "herbalife_raw_capture_path" {
  description = "Blob prefix where JetOps maintenance capture files land in the raw container"
  value       = "raw/jetops-maintenance/${azurerm_eventhub_namespace.herbalife_ns.name}/${azurerm_eventhub.herbalife_hub.name}"
}

output "herbalife_databricks_workspace_name" {
  description = "Name of the Herbalife Databricks workspace"
  value       = var.herbalife_databricks_workspace_name
}

output "herbalife_databricks_workspace_id" {
  description = "ID of the Herbalife Databricks workspace (null while it is deleted)"
  value       = one(azurerm_databricks_workspace.HL_herbalife_dev[*].id)
}

output "herbalife_databricks_workspace_url" {
  description = "Databricks host URL (changes each time the workspace is recreated; null while it is deleted)"
  value       = one([for w in azurerm_databricks_workspace.HL_herbalife_dev : "https://${w.workspace_url}"])
}

output "herbalife_search_service_name" {
  description = "Name of the Azure AI Search service used for maintenance-history RAG"
  value       = var.herbalife_search_service_name
}

output "herbalife_search_service_endpoint" {
  description = "Query endpoint for the Azure AI Search service"
  value       = "https://${var.herbalife_search_service_name}.search.windows.net"
}

output "demo_up" {
  description = "Whether the demo-state tag says the demo is up (Search, capture and Databricks on)"
  value       = local.demo_up
}

output "herbalife_application_insights_name" {
  description = "Name of the Application Insights resource used for Foundry agent tracing"
  value       = azurerm_application_insights.HL_herbalife_dev.name
}

output "herbalife_application_insights_id" {
  description = "ID of the Application Insights resource used for Foundry agent tracing"
  value       = azurerm_application_insights.HL_herbalife_dev.id
}
