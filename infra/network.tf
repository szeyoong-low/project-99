# Both resource groups were created by scripts/bootstrap-azure.sh
data "azurerm_resource_group" "production" {
  name = "rg-doc-status-production"
}

data "azurerm_resource_group" "bootstrap" {
  name = "rg-doc-status-bootstrap"
}

resource "azurerm_virtual_network" "production" {
  name                = "vnet-doc-status-production"
  resource_group_name = data.azurerm_resource_group.production.name
  location            = data.azurerm_resource_group.production.location
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "production" {
  name                 = "snet-doc-status-production"
  resource_group_name  = data.azurerm_resource_group.production.name
  virtual_network_name = azurerm_virtual_network.production.name
  address_prefixes     = ["10.0.0.0/24"]
}

# Only Caddy is reachable (ADR-0008). Azure's built-in DenyAllInbound rule
# blocks every other port from the internet, including 22.
resource "azurerm_network_security_group" "production" {
  name                = "nsg-doc-status-production"
  resource_group_name = data.azurerm_resource_group.production.name
  location            = data.azurerm_resource_group.production.location

  security_rule {
    name                       = "AllowWebInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "Internet"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_ranges    = ["80", "443"]
  }
}

resource "azurerm_subnet_network_security_group_association" "production" {
  subnet_id                 = azurerm_subnet.production.id
  network_security_group_id = azurerm_network_security_group.production.id
}
