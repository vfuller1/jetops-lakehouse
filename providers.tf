terraform {
  required_version = ">= 1.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.80.0"
    }
  }

  # This block keeps your local environment in sync with Azure and GitHub
  backend "azurerm" {
    resource_group_name   = "rg-jetops-tfstate-rebuild"
    storage_account_name  = "stjetopstf9260b4e3"
    container_name        = "tfstate"
    key                   = "terraform.tfstate"
    # The state account has shared-key access disabled, so authenticate with Entra ID.
    use_azuread_auth      = true
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
    # New flag: Allows Terraform to delete the old Resource Group even if it contains DNS zones or other resources
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}
