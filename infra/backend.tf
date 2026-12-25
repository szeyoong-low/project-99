# The storage account and container are made by scripts/bootstrap-azure.sh
terraform {
  backend "azurerm" {
    storage_account_name = "stdocstatustofu"
    container_name       = "opentofu"
    key                  = "production.tfstate"

    # No account keys, use Entra ID
    use_azuread_auth = true
  }
}
