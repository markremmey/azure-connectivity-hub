variable "resource_group_name" {
  type        = string
  description = "Resource group name for the connectivity hub."
}

variable "location" {
  type        = string
  description = "Azure region for all resources."
}

variable "subscription_id" {
  type        = string
  description = "The Subscription ID to use for all resources."
}

variable "tags" {
  type        = map(string)
  description = "Optional resource tags."
  default     = {}
}

variable "vnet_name" {
  type        = string
  description = "Virtual network name."
  default     = "hub-vnet"
}

variable "address_space" {
  type        = list(string)
  description = "Address space for the VNet."
  default     = ["10.0.0.0/16"]
}

variable "subnets" {
  type        = map(string)
  description = "Legacy subnet map kept for compatibility with existing tfvars."
  default     = {}
}

variable "eventgrid_system_topic_name" {
  type        = string
  description = "Event Grid system topic name."
  default     = "teststoragehubvnet-57d86531-1274-44c6-bd65-78f3546ce34e"
}

variable "storage_account_name" {
  type        = string
  description = "Optional storage account name override. Leave empty to use a randomized name."
  default     = ""
}

variable "storage_account_name_prefix" {
  type        = string
  description = "Prefix used when generating a randomized storage account name."
  default     = "teststoragehubvnet"
}

variable "storage_account_suffix_length" {
  type        = number
  description = "Length of the random suffix appended to the storage account name prefix."
  default     = 6
}

variable "storage_container_name" {
  type        = string
  description = "Storage container name."
  default     = "test"
}

variable "private_dns_resolver_inbound_ip" {
  type        = string
  description = "Private IP for the DNS resolver inbound endpoint."
  default     = "10.0.1.68"
}

variable "azd_env_name" {
  type        = string
  description = "Environment tag value used on private DNS zones."
  default     = "zta-fd-test-12-15"
}

variable "data_scanner_endpoint_resource_id" {
  type        = string
  description = "Resource ID for the storage data scanner private link access."
  default     = "/subscriptions/253f778b-553f-4871-b143-123f314c45c1/providers/Microsoft.Security/datascanners/storageDataScanner"
}

variable "data_scanner_endpoint_tenant_id" {
  type        = string
  description = "Tenant ID for the storage data scanner private link access."
  default     = "16b3c013-d300-468d-ac64-7eda0820b6d3"
}

variable "vpn_bgp_apipa_addresses_default" {
  type        = list(string)
  description = "APIPA addresses for the default VPN gateway BGP peering address."
  default     = ["169.254.21.1"]
}

variable "vpn_bgp_apipa_addresses_active" {
  type        = list(string)
  description = "APIPA addresses for the active-active VPN gateway BGP peering address."
  default     = ["169.254.21.2"]
}
