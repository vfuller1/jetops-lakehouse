# Demo on/off switch.
#
# The Demo Up / Demo Down workflows (and the Cloud Shell scripts) set the tag
# demo-state=up|down on the Terraform state resource group. Every plan reads it,
# so a push to main while the demo is shut down keeps Search, Event Hubs capture
# and the Databricks workspace off instead of quietly recreating them.
# A missing tag counts as "up".
data "azurerm_resource_group" "demo_state" {
  name = var.demo_state_resource_group_name
}

locals {
  demo_up = lookup(data.azurerm_resource_group.demo_state.tags, "demo-state", "up") != "down"

  # Deleting the workspace removes its managed NAT gateway (~$36/mo). Recreating it
  # adds a few minutes to bring-back and gives it a new host URL; Demo Up then
  # redeploys the cluster, notebooks and jobs with databricks_cluster/.
  databricks_enabled = local.demo_up || var.keep_databricks_when_down
}

# These resources became conditional (count); keep their existing state.
moved {
  from = azurerm_search_service.HL_herbalife_dev
  to   = azurerm_search_service.HL_herbalife_dev[0]
}

moved {
  from = azurerm_databricks_workspace.HL_herbalife_dev
  to   = azurerm_databricks_workspace.HL_herbalife_dev[0]
}
