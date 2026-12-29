# Data-plane roles for the GitHub Actions service principal, so the Demo Up
# workflow can rebuild the Search index (embeddings), publish the agent and run
# the smoke-test question. Owner on the subscription doesn't include these.
# (The owner's own roles were assigned by hand and are left alone.)

resource "azurerm_role_assignment" "ci_openai_user" {
  scope                            = azurerm_cognitive_account.foundry.id
  role_definition_name             = "Cognitive Services OpenAI User"
  principal_id                     = var.ci_principal_object_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

# "Azure AI User" (shown as "Foundry User"); assigned by ID because the name lookup fails.
resource "azurerm_role_assignment" "ci_ai_user" {
  scope                            = azurerm_cognitive_account.foundry.id
  role_definition_id               = "/subscriptions/${var.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/53ca6127-db72-4b80-b1b0-d745d6d5456d"
  principal_id                     = var.ci_principal_object_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
