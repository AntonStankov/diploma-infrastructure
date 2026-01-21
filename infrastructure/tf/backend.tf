terraform {
  backend "azurerm" {
    resource_group_name  = "tfstate-rg"
    storage_account_name = "tfstateanton"
    container_name       = "tfstateresources"
    key                  = "prod.tfstate"
  }
}