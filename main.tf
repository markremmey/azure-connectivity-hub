terraform {
  required_version = ">= 1.3.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.47.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.6.3"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

resource "random_string" "storage_suffix" {
  length  = var.storage_account_suffix_length
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  storage_account_name_final = var.storage_account_name != "" ? var.storage_account_name : substr(lower(replace("${var.storage_account_name_prefix}${random_string.storage_suffix.result}", "-", "")), 0, 24)
}

resource "azurerm_resource_group" "this" {
  location   = var.location
  name       = var.resource_group_name
  tags       = var.tags
}

# resource "azurerm_eventgrid_system_topic" "this" {
#   location               = var.location
#   name                   = var.eventgrid_system_topic_name
#   resource_group_name    = azurerm_resource_group.this.name
#   source_resource_id     = azurerm_storage_account.this.id
#   tags                   = var.tags
#   topic_type             = "microsoft.storage.storageaccounts"
# }

# resource "azurerm_eventgrid_system_topic_event_subscription" "this" {
#   advanced_filtering_on_arrays_enabled = false
#   event_delivery_schema                = "EventGridSchema"
#   included_event_types                 = ["Microsoft.Storage.BlobCreated", "Microsoft.Storage.BlobRenamed"]
#   labels                               = []
#   name                                 = "StorageAntimalwareSubscription"
#   resource_group_name                  = azurerm_resource_group.this.name
#   system_topic                         = azurerm_eventgrid_system_topic.this.name

#   advanced_filter {
#     string_contains {
#       key    = "data.blobType"
#       values = ["BlockBlob"]
#     }
#   }

#   retry_policy {
#     event_time_to_live    = 1440
#     max_delivery_attempts = 30
#   }
# }

# resource "azurerm_firewall" "this" {
#   dns_proxy_enabled   = false
#   location            = var.location
#   name                = "hub-vnet-Firewall"
#   resource_group_name = azurerm_resource_group.this.name
#   sku_name            = "AZFW_VNet"
#   sku_tier            = "Standard"
#   tags                = var.tags
#   threat_intel_mode   = "Alert"
#   zones               = []

#   ip_configuration {
#     name                 = "ipConfig"
#     public_ip_address_id = azurerm_public_ip.firewall.id
#     subnet_id            = azurerm_subnet.azure_firewall.id
#   }
# }

resource "azurerm_private_dns_resolver" "this" {
  location            = var.location
  name                = "dns-resolver"
  resource_group_name = azurerm_resource_group.this.name
  tags                = var.tags
  virtual_network_id  = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_resolver_inbound_endpoint" "this" {
  location                = var.location
  name                    = "inbound-hub-endpoint"
  private_dns_resolver_id = azurerm_private_dns_resolver.this.id
  tags                    = var.tags

  ip_configurations {
    private_ip_address           = var.private_dns_resolver_inbound_ip
    private_ip_allocation_method = "Static"
    subnet_id                    = azurerm_subnet.dns_inbound.id
  }
}

resource "azurerm_private_dns_resolver_outbound_endpoint" "this" {
  location                = var.location
  name                    = "OutboundEndpoint"
  private_dns_resolver_id = azurerm_private_dns_resolver.this.id
  subnet_id               = azurerm_subnet.dns_outbound.id
  tags                    = var.tags
}

resource "azurerm_network_security_group" "dns_inbound" {
  location            = var.location
  name                = "hub-vnet-AzurePrivateDnsResolverInboundEndpoint-nsg-${var.location}"
  resource_group_name = azurerm_resource_group.this.name
  security_rule       = []
  tags                = var.tags
}

resource "azurerm_network_security_group" "dns_outbound" {
  location            = var.location
  name                = "hub-vnet-OutboundEdnpoint-nsg-${var.location}"
  resource_group_name = azurerm_resource_group.this.name
  security_rule       = []
  tags                = var.tags
}

resource "azurerm_network_security_group" "default" {
  location            = var.location
  name                = "hub-vnet-default-nsg-${var.location}"
  resource_group_name = azurerm_resource_group.this.name
  security_rule       = []
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "agentsvc" {
  name                = "privatelink.agentsvc.azure.automation.net"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "agentsvc" {
  name                  = "hub-vnet-link"
  private_dns_zone_name = azurerm_private_dns_zone.agentsvc.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "applicationinsights" {
  name                = "privatelink.applicationinsights.io"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "applicationinsights" {
  name                  = "HubLink"
  private_dns_zone_name = azurerm_private_dns_zone.applicationinsights.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "azconfig" {
  name                = "privatelink.azconfig.io"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "azconfig" {
  name                  = "hublink"
  private_dns_zone_name = azurerm_private_dns_zone.azconfig.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "azurecr" {
  name                = "privatelink.azurecr.io"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "azurecr" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.azurecr.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.this.name
  tags                = var.tags

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

# resource "azurerm_private_dns_a_record" "storage" {
#   name                = local.storage_account_name_final
#   records             = ["10.0.0.4"]
#   resource_group_name = azurerm_resource_group.this.name
#   tags                = var.tags
#   ttl                 = 3600
#   zone_name           = azurerm_private_dns_zone.blob.name
# }

resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                  = "scnwzxuuolgio"
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "cognitiveservices" {
  name                = "privatelink.cognitiveservices.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "cognitiveservices" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.cognitiveservices.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "documents" {
  name                = "privatelink.documents.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "documents" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.documents.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "monitor" {
  name                = "privatelink.monitor.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "monitor" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.monitor.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "ods" {
  name                = "privatelink.ods.opinsights.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "ods" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.ods.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "oms" {
  name                = "privatelink.oms.opinsights.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "oms" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.oms.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "openai" {
  name                = "privatelink.openai.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "openai" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.openai.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "search" {
  name                = "privatelink.search.windows.net"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "search" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.search.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "services_ai" {
  name                = "privatelink.services.ai.azure.com"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "services_ai" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.services_ai.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "vaultcore" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "vaultcore" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.vaultcore.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

resource "azurerm_private_dns_zone" "containerapps" {
  name                = "privatelink.westus3.azurecontainerapps.io"
  resource_group_name = azurerm_resource_group.this.name
  tags = merge(var.tags, {
    azd-env-name = var.azd_env_name
  })

  soa_record {
    email        = "azureprivatedns-host.microsoft.com"
    expire_time  = 2419200
    minimum_ttl  = 10
    refresh_time = 3600
    retry_time   = 300
    tags         = {}
    ttl          = 3600
  }
}

resource "azurerm_private_dns_zone_virtual_network_link" "containerapps" {
  name                  = "HubVnetLink"
  private_dns_zone_name = azurerm_private_dns_zone.containerapps.name
  registration_enabled  = false
  resolution_policy     = "Default"
  resource_group_name   = azurerm_resource_group.this.name
  tags                  = var.tags
  virtual_network_id    = azurerm_virtual_network.this.id
}

# resource "azurerm_private_endpoint" "storage" {
#   location            = var.location
#   name                = "pe-storage-hub-test"
#   resource_group_name = azurerm_resource_group.this.name
#   subnet_id           = azurerm_subnet.default.id
#   tags                = var.tags

#   private_service_connection {
#     is_manual_connection           = false
#     name                           = "pe-storage-hub-test_9f297997-d59a-48dd-97c7-940486212825"
#     private_connection_resource_id = azurerm_storage_account.this.id
#     subresource_names              = ["blob"]
#   }
# }

# resource "azurerm_public_ip" "firewall" {
#   allocation_method       = "Static"
#   ddos_protection_mode    = "VirtualNetworkInherited"
#   idle_timeout_in_minutes = 4
#   ip_tags                 = {}
#   ip_version              = "IPv4"
#   location                = var.location
#   name                    = "hub-vnet-firewall"
#   resource_group_name     = azurerm_resource_group.this.name
#   sku                     = "Standard"
#   sku_tier                = "Regional"
#   tags                    = var.tags
#   zones                   = []
# }

resource "azurerm_public_ip" "vpn" {
  allocation_method       = "Static"
  ddos_protection_mode    = "VirtualNetworkInherited"
  idle_timeout_in_minutes = 4
  ip_tags                 = {}
  ip_version              = "IPv4"
  location                = var.location
  name                    = "vpn-public-ip"
  resource_group_name     = azurerm_resource_group.this.name
  sku                     = "Standard"
  sku_tier                = "Regional"
  tags                    = var.tags
  zones                   = ["1", "2", "3"]
}

resource "azurerm_public_ip" "vpngw_primary" {
  allocation_method       = "Static"
  ddos_protection_mode    = "VirtualNetworkInherited"
  idle_timeout_in_minutes = 4
  ip_tags                 = {}
  ip_version              = "IPv4"
  location                = var.location
  name                    = "vpngw-publicip"
  resource_group_name     = azurerm_resource_group.this.name
  sku                     = "Standard"
  sku_tier                = "Regional"
  tags                    = var.tags
  zones                   = ["1", "2", "3"]
}

resource "azurerm_public_ip" "vpngw_secondary" {
  allocation_method       = "Static"
  ddos_protection_mode    = "VirtualNetworkInherited"
  idle_timeout_in_minutes = 4
  ip_tags                 = {}
  ip_version              = "IPv4"
  location                = var.location
  name                    = "vpngw-publicip-2"
  resource_group_name     = azurerm_resource_group.this.name
  sku                     = "Standard"
  sku_tier                = "Regional"
  tags                    = var.tags
  zones                   = ["1", "2", "3"]
}

resource "azurerm_virtual_network_gateway" "this" {
  active_active                         = true
  bgp_route_translation_for_nat_enabled = false
  dns_forwarding_enabled                = false
  enable_bgp                            = true
  generation                            = "Generation2"
  ip_sec_replay_protection_enabled      = true
  location                              = var.location
  name                                  = "vpngw-hub"
  private_ip_address_enabled            = false
  remote_vnet_traffic_enabled           = false
  resource_group_name                   = azurerm_resource_group.this.name
  sku                                   = "VpnGw2AZ"
  tags                                  = var.tags
  type                                  = "Vpn"
  virtual_wan_traffic_enabled           = false
  vpn_type                              = "RouteBased"

  bgp_settings {
    asn         = 65515
    peer_weight = 0

    peering_addresses {
      apipa_addresses       = var.vpn_bgp_apipa_addresses_default
      ip_configuration_name = "default"
    }

    peering_addresses {
      apipa_addresses       = var.vpn_bgp_apipa_addresses_active
      ip_configuration_name = "activeActive"
    }
  }

  custom_route {
    address_prefixes = []
  }

  ip_configuration {
    name                          = "default"
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vpngw_primary.id
    subnet_id                     = azurerm_subnet.gateway.id
  }

  ip_configuration {
    name                          = "activeActive"
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vpngw_secondary.id
    subnet_id                     = azurerm_subnet.gateway.id
  }

  ip_configuration {
    name                          = "vpn-public-ip"
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vpn.id
    subnet_id                     = azurerm_subnet.gateway.id
  }

  vpn_client_configuration {
    aad_audience         = "c632b3df-fb67-4d84-bdcf-b95ad541b5c8"
    aad_issuer           = "https://sts.windows.net/16b3c013-d300-468d-ac64-7eda0820b6d3/"
    aad_tenant           = "https://login.microsoftonline.com/16b3c013-d300-468d-ac64-7eda0820b6d3/"
    address_space        = ["172.16.0.0/24"]
    vpn_auth_types       = ["AAD"]
    vpn_client_protocols = ["OpenVPN"]
  }
}

resource "azurerm_virtual_network" "this" {
  address_space                  = var.address_space
  dns_servers                    = []
  flow_timeout_in_minutes        = 4
  location                       = var.location
  name                           = var.vnet_name
  private_endpoint_vnet_policies = "Disabled"
  resource_group_name            = azurerm_resource_group.this.name
  tags                           = var.tags
}

# resource "azurerm_subnet" "azure_firewall" {
#   address_prefixes                              = ["10.0.1.0/26"]
#   default_outbound_access_enabled               = false
#   name                                          = "AzureFirewallSubnet"
#   private_endpoint_network_policies             = "Disabled"
#   private_link_service_network_policies_enabled = true
#   resource_group_name                           = azurerm_resource_group.this.name
#   service_endpoint_policy_ids                   = []
#   service_endpoints                             = []
#   virtual_network_name                          = azurerm_virtual_network.this.name
# }

resource "azurerm_subnet" "dns_inbound" {
  address_prefixes                              = ["10.0.1.64/28"]
  default_outbound_access_enabled               = false
  name                                          = "AzurePrivateDnsResolverInboundEndpoint"
  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  resource_group_name                           = azurerm_resource_group.this.name
  service_endpoint_policy_ids                   = []
  service_endpoints                             = []
  virtual_network_name                          = azurerm_virtual_network.this.name

  delegation {
    name = "Microsoft.Network.dnsResolvers"

    service_delegation {
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      name    = "Microsoft.Network/dnsResolvers"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "dns_inbound" {
  network_security_group_id = azurerm_network_security_group.dns_inbound.id
  subnet_id                 = azurerm_subnet.dns_inbound.id
}

resource "azurerm_subnet" "gateway" {
  address_prefixes                              = ["10.0.1.128/25"]
  default_outbound_access_enabled               = false
  name                                          = "GatewaySubnet"
  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  resource_group_name                           = azurerm_resource_group.this.name
  service_endpoint_policy_ids                   = []
  service_endpoints                             = []
  virtual_network_name                          = azurerm_virtual_network.this.name
}

resource "azurerm_subnet" "dns_outbound" {
  address_prefixes                              = ["10.0.1.80/28"]
  default_outbound_access_enabled               = false
  name                                          = "OutboundEdnpoint"
  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  resource_group_name                           = azurerm_resource_group.this.name
  service_endpoint_policy_ids                   = []
  service_endpoints                             = []
  virtual_network_name                          = azurerm_virtual_network.this.name

  delegation {
    name = "Microsoft.Network.dnsResolvers"

    service_delegation {
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      name    = "Microsoft.Network/dnsResolvers"
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "dns_outbound" {
  network_security_group_id = azurerm_network_security_group.dns_outbound.id
  subnet_id                 = azurerm_subnet.dns_outbound.id
}

resource "azurerm_subnet" "default" {
  address_prefixes                              = ["10.0.0.0/24"]
  default_outbound_access_enabled               = false
  name                                          = "default"
  private_endpoint_network_policies             = "Disabled"
  private_link_service_network_policies_enabled = true
  resource_group_name                           = azurerm_resource_group.this.name
  service_endpoint_policy_ids                   = []
  service_endpoints                             = []
  virtual_network_name                          = azurerm_virtual_network.this.name
}

resource "azurerm_subnet_network_security_group_association" "default" {
  network_security_group_id = azurerm_network_security_group.default.id
  subnet_id                 = azurerm_subnet.default.id
}

# resource "azurerm_storage_account" "this" {
#   access_tier                       = "Hot"
#   account_kind                      = "StorageV2"
#   account_replication_type          = "LRS"
#   account_tier                      = "Standard"
#   allow_nested_items_to_be_public   = false
#   cross_tenant_replication_enabled  = false
#   default_to_oauth_authentication   = false
#   dns_endpoint_type                 = "Standard"
#   https_traffic_only_enabled        = true
#   infrastructure_encryption_enabled = false
#   is_hns_enabled                    = false
#   large_file_share_enabled          = true
#   local_user_enabled                = true
#   location                          = var.location
#   min_tls_version                   = "TLS1_2"
#   name                              = local.storage_account_name_final
#   nfsv3_enabled                     = false
#   public_network_access_enabled     = false
#   queue_encryption_key_type         = "Service"
#   resource_group_name               = azurerm_resource_group.this.name
#   sftp_enabled                      = false
#   shared_access_key_enabled         = false
#   table_encryption_key_type         = "Service"
#   tags                              = var.tags

#   blob_properties {
#     change_feed_enabled           = false
#     # change_feed_retention_in_days = 0
#     last_access_time_enabled      = false
#     versioning_enabled            = false

#     container_delete_retention_policy {
#       days = 7
#     }

#     delete_retention_policy {
#       days                     = 7
#       permanent_delete_enabled = false
#     }
#   }

#   network_rules {
#     bypass         = ["AzureServices"]
#     default_action = "Deny"
#     ip_rules       = []

#     private_link_access {
#       endpoint_resource_id = var.data_scanner_endpoint_resource_id
#       endpoint_tenant_id   = var.data_scanner_endpoint_tenant_id
#     }

#     virtual_network_subnet_ids = []
#   }

#   share_properties {
#     retention_policy {
#       days = 7
#     }
#   }
# }

# resource "azurerm_storage_container" "this" {
#   container_access_type = "private"
#   metadata              = {}
#   name                  = var.storage_container_name
#   storage_account_id    = azurerm_storage_account.this.id
# }
