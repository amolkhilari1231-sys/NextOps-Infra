module "resource_group" {
  source = "../../Modules/azurerm_resource_group"

  resource_groups = var.resource_groups
}

module "virtual_network" {
  source = "../../Modules/azurerm_virtual_network"

  virtual_networks = var.virtual_networks

  depends_on = [module.resource_group]
}

module "subnets" {
  source = "../../Modules/azurerm_subnet"

  subnets = var.subnets

  depends_on = [module.virtual_network]
}

module "virtual_machines" {
  source = "../../Modules/azurerm_virtual_machine"

  virtual_machines = var.virtual_machines

  depends_on       = [module.subnets]
}
