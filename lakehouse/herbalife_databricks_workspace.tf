# Deleted while the demo is down unless keep_databricks_when_down (see demo_state.tf).
# Notebooks, jobs and the cluster are restored by databricks_cluster/ on bring-back;
# lakehouse data lives in the storage account, so nothing is lost.
resource "azurerm_databricks_workspace" "HL_herbalife_dev" {
  count               = local.databricks_enabled ? 1 : 0
  name                = var.herbalife_databricks_workspace_name
  resource_group_name = azurerm_resource_group.HL_herbalife_dev_core.name
  location            = azurerm_resource_group.HL_herbalife_dev_core.location
  # Standard tier can no longer be created (retired April 2026).
  sku  = "premium"
  tags = local.herbalife_common_tags
}
