output "foundry_account_endpoint" {
  description = "Foundry account endpoint"
  value       = azurerm_cognitive_account.foundry.endpoint
}

output "foundry_project_endpoint" {
  description = "Project endpoint used by the scripts (FOUNDRY_PROJECT_ENDPOINT)"
  value       = "https://${var.account_name}.services.ai.azure.com/api/projects/${var.project_name}"
}

output "content_filter_policy" {
  description = "RAI policy attached to the chat deployment"
  value       = azurerm_cognitive_account_rai_policy.jetops.name
}
