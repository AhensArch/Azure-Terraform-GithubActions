Here is the complete, updated `main.tf` combining your existing Azure VNet, subnet, public IP, NIC, and Ubuntu VM with the `azurerm` backend (`key = "terraform.tfstate"`), NSG (allowing SSH and HTTP), and `cloud-init` Nginx setup:

```hcl
# 1. Define the Provider & Backend
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.0.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "kml_rg_main-f646fedd88324fec"
    storage_account_name = "stellarstate1776163513"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}

provider "azurerm" {
  features {}
  skip_provider_registration = true
}

# 2. Reference EXISTING Resource Group (The Sandbox one)
data "azurerm_resource_group" "sandbox_rg" {
  name = "kml_rg_main-f646fedd88324fec"
}

# 3. Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "stellar-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = data.azurerm_resource_group.sandbox_rg.location
  resource_group_name = data.azurerm_resource_group.sandbox_rg.name
}

# 4. Subnet
resource "azurerm_subnet" "subnet" {
  name                 = "internal"
  resource_group_name  = data.azurerm_resource_group.sandbox_rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}

# 5. Public IP
resource "azurerm_public_ip" "pip" {
  name                = "stellar-ip"
  location            = data.azurerm_resource_group.sandbox_rg.location
  resource_group_name = data.azurerm_resource_group.sandbox_rg.name
  allocation_method   = "Static"
}

# 6. Network Security Group (Allow SSH & HTTP)
resource "azurerm_network_security_group" "nsg" {
  name                = "stellar-nsg"
  location            = data.azurerm_resource_group.sandbox_rg.location
  resource_group_name = data.azurerm_resource_group.sandbox_rg.name

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 7. Network Interface
resource "azurerm_network_interface" "nic" {
  name                = "stellar-nic"
  location            = data.azurerm_resource_group.sandbox_rg.location
  resource_group_name = data.azurerm_resource_group.sandbox_rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 8. Virtual Machine with Nginx via cloud-init
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "stellar-VM-01"
  resource_group_name = data.azurerm_resource_group.sandbox_rg.name
  location            = data.azurerm_resource_group.sandbox_rg.location
  size                = "Standard_B1s"
  admin_username      = "stellar"
  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  custom_data = base64encode(<<-EOF
    #cloud-config
    package_update: true
    packages:
      - nginx
    runcmd:
      - echo "<h1>Stellar VM Nginx is running</h1>" > /var/www/html/index.html
      - systemctl enable --now nginx
      - systemctl reload nginx
  EOF
  )

  admin_ssh_key {
    username   = "stellar"
    public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDsTV7L917uHim+Uvgj7eo8+UlTfJ6zAYBQ0jHaq4MhAyHxYz24Ml4SCXUEs3cPZUYsLu5GGuTO5kk1uyJGgimszeMT3+mjVJp0ZIGhQR+thTXltMur22ELMPeQZiamerCeEgCDDPeDs53kwOuKViMsUBRPAJ90OzyGDhsVKqLrrBcNQHVZpuz+egdmpT2fSCpGl48mpyk83OIJe8JhHukT9OfTdQSTkTOOcaUmzIDmfHEbUaakjk/uu3V+f9b3tdQ0rdY+n4p4wbDh80WbzUc7GzmQRxP/6ShcMu2Jr8N6KqVW8pcrqbIDGcxU4D5tTCRr5cT1exGLvTYvKygvTmW5xjxQso2ozQRneac3ceg8kmZzye3r34EDvw/DCuZZme98s8FwYR6fC4JHVevLGfeH7ZM9vAIFN05kIN3iNHzxns2hREpy46cV95p5oZwgDr7rkp7N+o7o5UaY5HGVAelGtSj7Csxc9+nUFvBW838K+PdXO/GFKpN/5kOidBMiTt27y/v6z5gQ7CqEsqATDhxDIs7gj08yjU5HEVdNt1KOROiXWiq9FlnG5rPrgmzXFP6btHqAfACth7IDZ+j4mbkYHQbpLz/hbsgzrx6llwFMPo/B8dkWi2FZC5CR6cf2XQWHHWZlTgNdihv7YlEOOtBbMfmd1g23M1nT3bNPU740KQ== your_email@example.com"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}

output "public_ip_address" {
  value = azurerm_public_ip.pip.ip_address
}

```
