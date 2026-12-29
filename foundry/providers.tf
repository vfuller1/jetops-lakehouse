terraform {
  # Expressions in import block ids need 1.6+
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      # Foundry projects (azurerm_cognitive_account_project) need a recent 4.x.
      version = ">= 4.67.0, < 5.0.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-jetops-tfstate-rebuild"
    storage_account_name = "stjetopstf9260b4e3"
    container_name       = "tfstate"
    key                  = "foundry.tfstate"
    # The state account has shared-key access disabled, so authenticate with Entra ID.
    use_azuread_auth = true
  }
}

provider "azurerm" {
  features {
    cognitive_account {
      # Deleting the account by mistake must not purge it; it can be recovered for 48h.
      purge_soft_delete_on_destroy = false
    }
  }
}
