terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.117"
    }
  }

  # State is kept outside the repo so the manual runs and the Jenkins job share it.
  # The path is given at init time:
  #   terraform init -backend-config="path=$HOME/terraform-state/ucm-azure.tfstate"
  backend "local" {}
}

# Uses the Azure CLI login (az login) of the user who runs Terraform.
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}
