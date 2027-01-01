terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  backend "azurerm" {
    storage_account_name = "sttfstate2440"
    container_name       = "tfstate"
    key                  = "platform.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {}
}
resource "azurerm_resource_group" "platform" {
  name     = "rg-platform"
  location = "swedencentral"

  tags = {
    project = "azure-platform"
    env     = "dev"
  }
}
variable "my_ip" {
  type = string
}

resource "azurerm_virtual_network" "main" {
  name                = "vnet-platform"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "nodes" {
  name                 = "snet-nodes"
  resource_group_name  = azurerm_resource_group.platform.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.1.0/24"]

  # So the Key Vault recognizes this subnet
  service_endpoint {
    service = "Microsoft.KeyVault"
  }
}

resource "azurerm_application_security_group" "control" {
  name                = "asg-control"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location
}

resource "azurerm_network_security_group" "nodes" {
  name                = "nsg-nodes"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location

  security_rule {
    name                       = "allow-ssh-my-ip"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = var.my_ip
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "22"
  }

  security_rule {
    name                                       = "allow-k8s-api-my-ip"
    priority                                   = 110
    direction                                  = "Inbound"
    access                                     = "Allow"
    protocol                                   = "Tcp"
    source_address_prefix                      = var.my_ip
    source_port_range                          = "*"
    destination_application_security_group_ids = [azurerm_application_security_group.control.id]
    destination_port_range                     = "6443"
  }

  security_rule {
    name                         = "allow-web"
    priority                     = 120
    direction                    = "Inbound"
    access                       = "Allow"
    protocol                     = "Tcp"
    source_address_prefix        = "Internet"
    source_port_range            = "*"
    destination_address_prefixes = ["10.0.1.4", "10.0.1.6"]
    destination_port_ranges      = ["30080", "30443"] # http, https
  }
}

resource "azurerm_subnet_network_security_group_association" "nodes" {
  subnet_id                 = azurerm_subnet.nodes.id
  network_security_group_id = azurerm_network_security_group.nodes.id
}

# --- 3 Rocky Linux VMs ---

locals {
  # name = availability zone
  vms = {
    "vm-control"  = "1"
    "vm-worker-1" = "2"
    "vm-worker-2" = "3"
  }
}

# One public IP per VM
resource "azurerm_public_ip" "vm" {
  for_each            = local.vms
  name                = "pip-${each.key}"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = [each.value]
}

# One network card (NIC) per VM: connects it to the subnet and its public IP
resource "azurerm_network_interface" "vm" {
  for_each            = local.vms
  name                = "nic-${each.key}"
  resource_group_name = azurerm_resource_group.platform.name
  location            = azurerm_resource_group.platform.location

  ip_configuration {
    name                          = "main"
    subnet_id                     = azurerm_subnet.nodes.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm[each.key].id
  }
}

# Put the control VM in asg-control, so the Kubernetes API rule (6443) applies to it
resource "azurerm_network_interface_application_security_group_association" "control" {
  network_interface_id          = azurerm_network_interface.vm["vm-control"].id
  application_security_group_id = azurerm_application_security_group.control.id
}

resource "azurerm_linux_virtual_machine" "vm" {
  for_each                   = local.vms
  name                       = each.key
  resource_group_name        = azurerm_resource_group.platform.name
  location                   = azurerm_resource_group.platform.location
  zone                       = each.value
  size                       = "Standard_D2as_v6"
  admin_username             = "rocky"
  network_interface_ids      = [azurerm_network_interface.vm[each.key].id]
  encryption_at_host_enabled = true
  secure_boot_enabled        = true
  vtpm_enabled               = true
  identity {
    type = "SystemAssigned"
  }
  # Public key only: the private key stays on my Mac
  admin_ssh_key {
    username   = "rocky"
    public_key = file("~/.ssh/azu_key.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "resf"
    offer     = "rockylinux-x86_64"
    sku       = "9-base"
    version   = "9.9.20261112"
  }

  # Needed for Marketplace images
  plan {
    publisher = "resf"
    product   = "rockylinux-x86_64"
    name      = "9-base"
  }
}

output "public_ips" {
  value = { for name, ip in azurerm_public_ip.vm : name => ip.ip_address }
}
