# 1. Resource group
resource "azurerm_resource_group" "ucm" {
  name     = "${var.prefix}-rg"
  location = var.location
  tags     = var.tags
}

# 2. Virtual network and 3. subnet
resource "azurerm_virtual_network" "ucm" {
  name                = "${var.prefix}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.ucm.location
  resource_group_name = azurerm_resource_group.ucm.name
  tags                = var.tags
}

resource "azurerm_subnet" "ucm" {
  name                 = "${var.prefix}-subnet"
  resource_group_name  = azurerm_resource_group.ucm.name
  virtual_network_name = azurerm_virtual_network.ucm.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4. Firewall (network security group): SSH, frontend and backend API
resource "azurerm_network_security_group" "ucm" {
  name                = "${var.prefix}-nsg"
  location            = azurerm_resource_group.ucm.location
  resource_group_name = azurerm_resource_group.ucm.name
  tags                = var.tags

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.allowed_ssh_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-Frontend-3000"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3000"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-Backend-5001"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5001"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 5. Attach the firewall to the subnet
resource "azurerm_subnet_network_security_group_association" "ucm" {
  subnet_id                 = azurerm_subnet.ucm.id
  network_security_group_id = azurerm_network_security_group.ucm.id
}

# 6. Static public IP
resource "azurerm_public_ip" "ucm" {
  name                = "${var.prefix}-pip"
  location            = azurerm_resource_group.ucm.location
  resource_group_name = azurerm_resource_group.ucm.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# 7. Network interface
resource "azurerm_network_interface" "ucm" {
  name                = "${var.prefix}-nic"
  location            = azurerm_resource_group.ucm.location
  resource_group_name = azurerm_resource_group.ucm.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.ucm.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.ucm.id
  }
}

# 8. Ubuntu 24.04 VM; cloud-init installs Docker and starts the UCM app
resource "azurerm_linux_virtual_machine" "ucm" {
  name                  = "${var.prefix}-vm"
  location              = azurerm_resource_group.ucm.location
  resource_group_name   = azurerm_resource_group.ucm.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  network_interface_ids = [azurerm_network_interface.ucm.id]
  tags                  = var.tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    name                 = "${var.prefix}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    admin_username      = var.admin_username
    repo_url            = var.repo_url
    repo_branch         = var.repo_branch
    mysql_root_password = var.mysql_root_password
    jwt_secret          = var.jwt_secret
  }))
}
