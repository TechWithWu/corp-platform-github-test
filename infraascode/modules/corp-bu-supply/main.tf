###############################################################################
# corp-bu-supply Sub-Module
# Provisions a dedicated resource group for supply business unit resources
###############################################################################

resource "azurerm_resource_group" "rg_bu_supply" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}
