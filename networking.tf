# networking.tf

# Resource Group
resource "azurerm_resource_group" "aviator" {
  name     = var.resource_group_name
  location = var.location
}

# Hub VNet (Networking & Edge Security)
resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub-aviator"
  location            = azurerm_resource_group.aviator.location
  resource_group_name = azurerm_resource_group.aviator.name
  address_space       = ["10.0.0.0/16"]
}

# Spoke VNet (Aviator Core Workloads)
resource "azurerm_virtual_network" "spoke" {
  name                = "vnet-spoke-aviator"
  location            = azurerm_resource_group.aviator.location
  resource_group_name = azurerm_resource_group.aviator.name
  address_space       = ["10.1.0.0/16"]
}

# Dedicated Subnet for SQL Managed Instance (Delegated)
resource "azurerm_subnet" "sql_subnet" {
  name                 = "snet-sql-aviator"
  resource_group_name  = azurerm_resource_group.aviator.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = ["10.1.2.0/24"]

  delegation {
    name = "managedinstancedelegation"
    service_delegation {
      name    = "Microsoft.Sql/managedInstances"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action", 
        "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
        "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action"
      ]
    }
  }
}

# New Subnet for Private Endpoints (No delegation!)
resource "azurerm_subnet" "endpoint_subnet" {
  name                 = "snet-endpoints-aviator"
  resource_group_name  = azurerm_resource_group.aviator.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = ["10.1.3.0/24"]
}

# Dedicated Subnet for AKS nodes. AKS previously had no vnet_subnet_id set,
# so it silently created its own separate, unpeered VNet instead of joining
# this one — meaning nothing running in AKS could ever reach the SQL private
# endpoint despite the allow-sql-from-aks NSG rule below. This subnet is what
# aks.tf's default_node_pool.vnet_subnet_id now points at.
resource "azurerm_subnet" "aks_subnet" {
  name                 = "snet-aks-aviator"
  resource_group_name  = azurerm_resource_group.aviator.name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = ["10.1.5.0/24"]
}

# Private DNS Zone for SQL Name Resolution
resource "azurerm_private_dns_zone" "sql_dns" {
  name                = "privatelink.database.windows.net"
  resource_group_name = azurerm_resource_group.aviator.name
}

# Link DNS Zone to the Spoke VNet
resource "azurerm_private_dns_zone_virtual_network_link" "sql_dns_link" {
  name                  = "sql-dns-link"
  resource_group_name   = azurerm_resource_group.aviator.name
  private_dns_zone_name = azurerm_private_dns_zone.sql_dns.name
  virtual_network_id    = azurerm_virtual_network.spoke.id
}

# VNet Peering
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                      = "hub-to-spoke"
  resource_group_name       = azurerm_resource_group.aviator.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.spoke.id
}