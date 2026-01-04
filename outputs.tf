output "resource_group_id" {
  value       = azurerm_resource_group.this.id
  description = "Resource group resource ID."
}

output "vnet_id" {
  value       = azurerm_virtual_network.this.id
  description = "Virtual network resource ID."
}

output "subnet_ids" {
  value = {
    default         = azurerm_subnet.default.id
    gateway         = azurerm_subnet.gateway.id
    dns_inbound     = azurerm_subnet.dns_inbound.id
    dns_outbound    = azurerm_subnet.dns_outbound.id
  }
  description = "Subnet IDs keyed by subnet name."
}
