# Connectivity VNet Hub (Minimum Viable)

This repo provisions a minimum viable Azure "virtual network connectivity hub" for testing VNet integrations, Private DNS Zones, private endpoints, VNet peering, and VPN scenarios. It is intentionally small but includes enough core networking and DNS plumbing to use as a shared hub in test environments.

## What it deploys
- Resource group and hub VNet.
- Subnets for default workloads, DNS resolver inbound/outbound, and GatewaySubnet.
- Private DNS Resolver (inbound/outbound endpoints) with delegated subnets.
- Private DNS Zones for common Azure private endpoint domains, linked to the hub VNet.
- Network security groups for hub subnets.
- VPN gateway (active-active, BGP enabled) with public IPs and AAD VPN client config.

Notes:
- Some resources (firewall, storage account, Event Grid) are present but commented out in `main.tf`.
- DNS zones and VPN settings are meant for testing and can be tailored via variables.

## Prerequisites
- Terraform >= 1.3
- Azure credentials with rights to create networking resources
- An Azure subscription ID

## Configure
Edit `terraform.tfvars` with your subscription and preferred settings:
```
resource_group_name = "connectivity-vnet"
location            = "westus3"
subscription_id     = "<your-subscription-id>"
```

Optional overrides are listed in `variables.tf`.

## Deploy
```
terraform init
terraform plan
terraform apply
```

## Outputs
After apply, Terraform will output:
- `resource_group_id`
- `vnet_id`
- `subnet_ids` (default, gateway, dns_inbound, dns_outbound)

## Cleanup
```
terraform destroy
```
