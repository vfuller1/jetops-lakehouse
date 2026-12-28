resource "azurerm_federated_identity_credential" "aviator_federated_credential" {
  name                = "fic-aviator-core-v2"
  audience            = ["api://AzureADTokenExchange"]
  issuer              = azurerm_kubernetes_cluster.aviator_core.oidc_issuer_url
  parent_id           = azurerm_user_assigned_identity.aviator_identity.id
  subject             = "system:serviceaccount:default:aviator-service-account"
  depends_on          = [azurerm_user_assigned_identity.aviator_identity]
}
