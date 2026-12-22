# 1. Configuración de Terraform: bloqueo de versiones
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0" # Acepta 4.x, nunca salta a 5.0
    }
  }
}

# 2. Proveedor de Azure
# La suscripción se lee de la variable de entorno ARM_SUBSCRIPTION_ID
provider "azurerm" {
  features {}
}

# 3. Grupo de recursos
resource "azurerm_resource_group" "rg" {
  name     = "rg-techustart-dev"
  location = var.azure_region
}

# 4. Red básica: red virtual, subred e IP pública
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-techustart"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "subnet-techustart"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "ip_publica" {
  name                = "ip-techustart"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard" # Azure ya retiró el SKU Basic
}

# 5. Grupo de seguridad: solo se abre el puerto 80 (HTTP) entrante
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-techustart"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Permitir-HTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 6. Interfaz de red: une la VM con la subred y la IP pública
resource "azurerm_network_interface" "nic" {
  name                = "nic-techustart"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "configuracion-ip"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.ip_publica.id
  }
}

# Sin esta asociación, el grupo de seguridad no se aplica a la VM
resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 7. Máquina virtual Linux
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-techustart"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.tamano_vm
  network_interface_ids = [azurerm_network_interface.nic.id]

  # Acceso solo con llave SSH, sin contraseña
  admin_username                  = "azureuser"
  disable_password_authentication = true

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand("~/.ssh/techustart_key.pub"))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Ubuntu Server 24.04 LTS de Canonical
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # 8. Automatización: instala Apache en el primer arranque
  custom_data = base64encode(<<-EOT
    #!/bin/bash
    export DEBIAN_FRONTEND=noninteractive
    sudo apt update && sudo apt install apache2 -y
    echo "<h1>TechUStart: servidor $(hostname) creado con Terraform</h1>" | sudo tee /var/www/html/index.html
  EOT
  )

  depends_on = [azurerm_network_interface_security_group_association.nic_nsg]
}

# 9. Salida: IP pública de la VM
output "ip_publica_vm" {
  description = "IP pública asignada a la VM"
  value       = azurerm_public_ip.ip_publica.ip_address
}
