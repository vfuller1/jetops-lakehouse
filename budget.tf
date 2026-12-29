# Monthly cost guardrail. Alerts go to everyone with the Owner role on the
# subscription, so no email address needs to live in the repo.
resource "azurerm_consumption_budget_subscription" "monthly" {
  name            = "budget-jetops-monthly"
  subscription_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  amount          = var.monthly_budget_usd
  time_grain      = "Monthly"

  time_period {
    # Must be the first day of a month; Azure keeps the budget running after it.
    start_date = "2026-12-01T00:00:00Z"
  }

  notification {
    enabled        = true
    operator       = "GreaterThan"
    threshold      = 80
    threshold_type = "Actual"
    contact_roles  = ["Owner"]
    contact_emails = var.budget_alert_emails
  }

  notification {
    enabled        = true
    operator       = "GreaterThan"
    threshold      = 100
    threshold_type = "Actual"
    contact_roles  = ["Owner"]
    contact_emails = var.budget_alert_emails
  }

  # Early warning: the month is on track to go over budget.
  notification {
    enabled        = true
    operator       = "GreaterThan"
    threshold      = 100
    threshold_type = "Forecasted"
    contact_roles  = ["Owner"]
    contact_emails = var.budget_alert_emails
  }
}
