# Reserved public IP for the aviator-service load balancer (dashboard + Gold API).
# Without it the IP is owned by Kubernetes and can change, which breaks the
# Foundry agent's OpenAPI tool and the jetops-gold-api-key connection.
# app/deployment.yaml points the service at this IP by name.
resource "azurerm_public_ip" "aviator_app" {
  name                = "pip-aviator-app"
  location            = azurerm_resource_group.aviator.location
  resource_group_name = azurerm_resource_group.aviator.name
  allocation_method   = "Static"
  sku                 = "Standard"
  # Stable DNS name: http://jetops-gold-9260b4e3.eastus2.cloudapp.azure.com
  domain_name_label = var.app_dns_label

  tags = {
    Environment = "Production"
    Project     = "Aviator Core"
  }
}

# The AKS cluster identity must be able to attach the IP, which lives outside
# the cluster's node resource group.
resource "azurerm_role_assignment" "aks_pip_network_contributor" {
  scope                = azurerm_resource_group.aviator.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aviator_identity.principal_id
}
