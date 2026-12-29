# Foundry account, project and model deployments.
#
# These were created by hand on 2026-12-26; the import blocks adopt them into
# this state on the first apply, without recreating anything. prevent_destroy
# makes any plan that would delete or replace them fail instead, so a drifted
# setting can never wipe the project (and its agent, connections and threads).
#
# Not managed here, on purpose:
# - Project connections (jetops-maintenance-search, jetops-gold-api-key): their
#   keys rotate with each Search recreate, so the Demo Up workflow re-PUTs them.
# - The agent: defined in code by scripts/manage_foundry_agent_versions.py,
#   which publishes a new version (Demo Up workflow, "publish_agent" input).

locals {
  account_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}/providers/Microsoft.CognitiveServices/accounts/${var.account_name}"
}

import {
  to = azurerm_cognitive_account.foundry
  id = local.account_id
}

import {
  to = azurerm_cognitive_account_project.copilot
  id = "${local.account_id}/projects/${var.project_name}"
}

import {
  to = azurerm_cognitive_deployment.chat
  id = "${local.account_id}/deployments/gpt-4-1-mini"
}

import {
  to = azurerm_cognitive_deployment.embedding
  id = "${local.account_id}/deployments/text-embedding-3-small"
}

resource "azurerm_cognitive_account" "foundry" {
  name                          = var.account_name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  kind                          = "AIServices"
  sku_name                      = "S0"
  custom_subdomain_name         = var.account_name
  project_management_enabled    = true
  public_network_access_enabled = true

  identity {
    type = "SystemAssigned"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_cognitive_account_project" "copilot" {
  name                 = var.project_name
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  location             = var.location

  identity {
    type = "SystemAssigned"
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Chat model used by the agent; Prompt Shields / content filters apply here.
resource "azurerm_cognitive_deployment" "chat" {
  name                 = "gpt-4-1-mini"
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  rai_policy_name      = azurerm_cognitive_account_rai_policy.jetops.name

  model {
    format  = "OpenAI"
    name    = "gpt-4.1-mini"
    version = "2025-04-14"
  }

  sku {
    name     = "GlobalStandard"
    capacity = var.chat_deployment_capacity
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Embeddings for the maintenance-history Search index.
resource "azurerm_cognitive_deployment" "embedding" {
  name                 = "text-embedding-3-small"
  cognitive_account_id = azurerm_cognitive_account.foundry.id

  model {
    format  = "OpenAI"
    name    = "text-embedding-3-small"
    version = "1"
  }

  sku {
    name     = "GlobalStandard"
    capacity = var.embedding_deployment_capacity
  }

  lifecycle {
    prevent_destroy = true
    # Embedding models have no content filtering; Azure fills in its default policy name.
    ignore_changes = [rai_policy_name]
  }
}
