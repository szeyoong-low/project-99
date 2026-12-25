# Separate from the VM, so replacing the VM keeps the address
resource "azurerm_public_ip" "production" {
  name                = "pip-doc-status-production"
  resource_group_name = data.azurerm_resource_group.production.name
  location            = data.azurerm_resource_group.production.location
  sku                 = "Standard"
  allocation_method   = "Static"
}

resource "azurerm_network_interface" "production" {
  name                = "nic-doc-status-production"
  resource_group_name = data.azurerm_resource_group.production.name
  location            = data.azurerm_resource_group.production.location

  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.production.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.production.id
  }
}
