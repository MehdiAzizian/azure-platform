# --- Load Balancer: internet :80 -> workers :30080, :443 -> :30443 ---

# The address visitors use
resource "azurerm_public_ip" "lb" {
  name                = "pip-lb"
  domain_name_label   = "mahdi"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
}

resource "azurerm_lb" "main" {
  name                = "lb-platform"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location
  sku                 = "Standard"

  frontend_ip_configuration {
    name                 = "front"
    public_ip_address_id = azurerm_public_ip.lb.id
  }
}

# Backend pool: an empty group
resource "azurerm_lb_backend_address_pool" "workers" {
  name            = "workers"
  loadbalancer_id = azurerm_lb.main.id
}

# Put the network cards of the 2 workers in the group
resource "azurerm_network_interface_backend_address_pool_association" "workers" {
  for_each                = toset(["vm-worker-1", "vm-worker-2"])
  network_interface_id    = azurerm_network_interface.vm[each.key].id
  ip_configuration_name   = "main"
  backend_address_pool_id = azurerm_lb_backend_address_pool.workers.id
}

# Health probe: does the worker answer on 30080?
resource "azurerm_lb_probe" "web" {
  name            = "probe-web"
  loadbalancer_id = azurerm_lb.main.id
  protocol        = "Tcp"
  port            = 30080
}

# The rule connects everything: front :80 -> workers :30080
resource "azurerm_lb_rule" "http" {
  name                           = "http"
  loadbalancer_id                = azurerm_lb.main.id
  frontend_ip_configuration_name = "front"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.workers.id]
  probe_id                       = azurerm_lb_probe.web.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 30080
}

# The same for https: front :443 -> workers :30443
resource "azurerm_lb_probe" "https" {
  name            = "probe-https"
  loadbalancer_id = azurerm_lb.main.id
  protocol        = "Tcp"
  port            = 30443
}

resource "azurerm_lb_rule" "https" {
  name                           = "https"
  loadbalancer_id                = azurerm_lb.main.id
  frontend_ip_configuration_name = "front"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.workers.id]
  probe_id                       = azurerm_lb_probe.https.id
  protocol                       = "Tcp"
  frontend_port                  = 443
  backend_port                   = 30443
}

output "lb_ip" {
  value = azurerm_public_ip.lb.ip_address
}
