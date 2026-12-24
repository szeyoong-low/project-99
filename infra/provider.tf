terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

# The subscription comes from ARM_SUBSCRIPTION_ID (see CONTRIBUTING.md).
# The bootstrap registers the resource providers, because the deploy identity
# has no role on the subscription that would let it.
provider "azurerm" {
  features {}
}
