# AI security settings for the demo / security-testing environment.

# --- Prompt Shields + content filters (attached to the chat deployment) ------
# Jailbreak = direct prompt injection in the user's message.
# Indirect Attack = injection hidden in grounding data (Search results, tool output).
# Set content_filter_block = false to annotate instead of block while red-teaming;
# detections still show up in the response annotations and in Log Analytics.
locals {
  # Category names as the API returns them (note "Selfharm"), so plans don't show drift.
  harm_filters = ["Hate", "Sexual", "Violence", "Selfharm"]
}

resource "azurerm_cognitive_account_rai_policy" "jetops" {
  name                 = "jetops-prompt-shields"
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  base_policy_name     = "Microsoft.DefaultV2"
  mode                 = "Default"

  dynamic "content_filter" {
    for_each = setproduct(local.harm_filters, ["Prompt", "Completion"])
    content {
      name               = content_filter.value[0]
      source             = content_filter.value[1]
      filter_enabled     = true
      block_enabled      = var.content_filter_block
      severity_threshold = var.content_filter_severity
    }
  }

  content_filter {
    name           = "Jailbreak"
    source         = "Prompt"
    filter_enabled = true
    block_enabled  = var.content_filter_block
    # Ignored by Azure for Prompt Shields / protected material, but the provider requires it.
    severity_threshold = "High"
  }

  content_filter {
    name               = "Indirect Attack"
    source             = "Prompt"
    filter_enabled     = true
    block_enabled      = var.content_filter_block
    severity_threshold = "High"
  }

  content_filter {
    name               = "Protected Material Text"
    source             = "Completion"
    filter_enabled     = true
    block_enabled      = var.content_filter_block
    severity_threshold = "High"
  }

  content_filter {
    name           = "Protected Material Code"
    source         = "Completion"
    filter_enabled = true
    # Annotate only: blocking code that matches public repos breaks ordinary answers.
    block_enabled      = false
    severity_threshold = "High"
  }
}

# --- Foundry audit + request logs to Log Analytics --------------------------
# Pay-per-GB ingestion, so ~$0 while the demo is idle. Query in law-herbalife-dev:
#   AzureDiagnostics | where ResourceProvider == "MICROSOFT.COGNITIVESERVICES"
data "azurerm_log_analytics_workspace" "lakehouse" {
  name                = var.log_analytics_workspace_name
  resource_group_name = var.resource_group_name
}

resource "azurerm_monitor_diagnostic_setting" "foundry" {
  name                       = "diag-foundry-to-law"
  target_resource_id         = azurerm_cognitive_account.foundry.id
  log_analytics_workspace_id = data.azurerm_log_analytics_workspace.lakehouse.id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

# --- Microsoft Defender for AI services -------------------------------------
# Subscription-wide threat protection for AI workloads: alerts for jailbreak
# attempts, sensitive-data leakage, credential theft, suspicious access, etc.
# AIPromptEvidence includes the offending prompt/response in each alert.
# Destroying this resource (enable_defender_for_ai = false) sets the plan back to Free.
resource "azurerm_security_center_subscription_pricing" "ai" {
  count         = var.enable_defender_for_ai ? 1 : 0
  tier          = "Standard"
  resource_type = "AI"

  extension {
    name = "AIPromptEvidence"
  }
}
