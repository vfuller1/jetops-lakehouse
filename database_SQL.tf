data "azurerm_client_config" "current" {}

# Azure SQL Logical Server
resource "azurerm_mssql_server" "aviator_sql" {
  # jetops02: jetops01 is already taken in eastus2 by a server from the blocked first attempt.
  name                = "sql-server-aviator-jetops02"
  resource_group_name = azurerm_resource_group.aviator.name
  # Separate region: new subscriptions can be blocked from creating SQL servers
  # in some regions. The private endpoint below stays in the VNet's region.
  location                      = coalesce(var.sql_location, azurerm_resource_group.aviator.location)
  version                       = "12.0"
  administrator_login           = "aviatoradmin"
  administrator_login_password  = var.sql_admin_password
  public_network_access_enabled = false

  # ADDED: This enables Microsoft Entra authentication for the server
  azuread_administrator {
    login_username = "vfuller100_outlook.com#EXT#@vfuller100outlook.onmicrosoft.com"
    object_id      = coalesce(var.sql_entra_admin_object_id, data.azurerm_client_config.current.object_id)
    tenant_id      = var.tenant_id
  }
}

# Azure SQL Database
resource "azurerm_mssql_database" "maintenance_db" {
  name      = "db-airplane-maintenance"
  server_id = azurerm_mssql_server.aviator_sql.id
  # Serverless: compute pauses after an hour without connections, so between
  # demos only storage is billed. The first query after a pause takes ~1 min.
  sku_name                    = "GP_S_Gen5_1"
  min_capacity                = 0.5
  auto_pause_delay_in_minutes = 60
  # vCore storage is billed on the configured maximum, not on what's used.
  max_size_gb = 5
}

# Private Endpoint for Secure DB Access
resource "azurerm_private_endpoint" "sql_endpoint" {
  name                = "pe-aviator-sql"
  location            = azurerm_resource_group.aviator.location
  resource_group_name = azurerm_resource_group.aviator.name
  subnet_id           = azurerm_subnet.endpoint_subnet.id

  private_service_connection {
    name                           = "sql-privatelink"
    private_connection_resource_id = azurerm_mssql_server.aviator_sql.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "sql-dns-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.sql_dns.id]
  }
}