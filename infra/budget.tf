variable "alert_email" {
  type        = string
  description = "Recipient of account-wide monthly spending alerts"
  sensitive   = true
  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", var.alert_email)) && !endswith(lower(var.alert_email), ".invalid")
    error_message = "Specify a monitored email address for billing alerts."
  }
}

variable "budget_usd" {
  description = "Account-wide daily and monthly limits before credits and monthly limit after credits, in USD"
  type = object({
    monthly       = number
    daily         = number
    after_credits = number
  })
  sensitive = true
  nullable  = false

  validation {
    condition     = alltrue([for amount in values(var.budget_usd) : amount > 0])
    error_message = "All budget amounts must be positive."
  }
}

resource "aws_budgets_budget" "monthly" {
  name         = "Cookustom-account-monthly"
  budget_type  = "COST"
  limit_amount = var.budget_usd.monthly
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_types {
    include_credit = false
    include_refund = false
  }

  dynamic "notification" {
    for_each = { actual50 = 50, actual80 = 80, actual100 = 100, forecast = 100 }
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = notification.key == "forecast" ? "FORECASTED" : "ACTUAL"
      subscriber_email_addresses = [var.alert_email]
    }
  }
}

resource "aws_budgets_budget" "daily" {
  name         = "Cookustom-account-daily"
  budget_type  = "COST"
  limit_amount = var.budget_usd.daily
  limit_unit   = "USD"
  time_unit    = "DAILY"

  cost_types {
    include_credit = false
    include_refund = false
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }
}

resource "aws_budgets_budget" "after_credits" {
  name         = "Cookustom-account-after-credits"
  budget_type  = "COST"
  limit_amount = var.budget_usd.after_credits
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_types {
    include_credit = true
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }
}
