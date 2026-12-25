resource "azurerm_dns_zone" "production" {
  name                = "doc-status.online"
  resource_group_name = data.azurerm_resource_group.production.name
}

resource "azurerm_dns_a_record" "apex" {
  name                = "@"
  zone_name           = azurerm_dns_zone.production.name
  resource_group_name = data.azurerm_resource_group.production.name
  ttl                 = 3600
  records             = [azurerm_public_ip.production.ip_address]
}

output "name_servers" {
  description = "Set all four at the registrar to delegate the domain."
  value       = azurerm_dns_zone.production.name_servers
}
