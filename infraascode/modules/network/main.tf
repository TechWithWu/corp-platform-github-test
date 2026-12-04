###############################################################################
# Network Sub-Module
# Provisions NSG with access restrictions and VNet with subnets using AVM
###############################################################################

resource "azurerm_network_security_group" "nsg_bu_eshop" {
  name                = var.nsg_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  # Allow inbound SQL traffic (port 1433) strictly from subnet_bu_shared
  security_rule {
    name                       = "Allow-SQL-From-SharedSubnet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "1433"
    source_address_prefixes    = var.subnet_bu_shared_prefixes
    destination_address_prefix = "*"
  }

  # Allow inbound HTTPS traffic (port 443) strictly from subnet_bu_shared
  security_rule {
    name                       = "Allow-HTTPS-From-SharedSubnet"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefixes    = var.subnet_bu_shared_prefixes
    destination_address_prefix = "*"
  }

  # Default Network Deny: Block all other inbound traffic into subnet_bu_eshop
  security_rule {
    name                       = "Deny-All-Other-Inbound"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

module "virtual_network" {
  source  = "Azure/avm-res-network-virtualnetwork/azurerm"
  version = "~> 0.8.0"

  name                = var.vnet_name
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.address_space

  subnets = {
    subnet_bu_shared = {
      name             = "subnet_bu_shared"
      address_prefixes = var.subnet_bu_shared_prefixes
      service_endpoints = [
        "Microsoft.KeyVault",
        "Microsoft.Sql",
        "Microsoft.ContainerRegistry"
      ]
    }
    subnet_bu_eshop = {
      name                      = "subnet_bu_eshop"
      address_prefixes          = var.subnet_bu_eshop_prefixes
      network_security_group_id = azurerm_network_security_group.nsg_bu_eshop.id
      service_endpoints         = ["Microsoft.KeyVault", "Microsoft.Sql"]
    }
    subnet_bu_eshop_pe = {
      name                              = "subnet_bu_eshop_pe"
      address_prefixes                  = var.subnet_bu_eshop_pe_prefixes
      private_endpoint_network_policies = "Enabled"
    }
  }

  tags = var.tags
}
