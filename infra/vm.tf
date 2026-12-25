# Made by scripts/bootstrap-azure.sh. It can read the Key Vault.
data "azurerm_user_assigned_identity" "vm" {
  name                = "id-doc-status-vm"
  resource_group_name = data.azurerm_resource_group.bootstrap.name
}

resource "azurerm_linux_virtual_machine" "production" {
  name                  = "vm-doc-status-production"
  resource_group_name   = data.azurerm_resource_group.production.name
  location              = data.azurerm_resource_group.production.location
  network_interface_ids = [azurerm_network_interface.production.id]

  # Resize to Standard_B2als_v2 at the first OOM kill (ADR-0006)
  size = "Standard_B2ats_v2"

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-26_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Can't be turned on later without replacing the VM
  secure_boot_enabled = true
  vtpm_enabled        = true

  os_disk {
    name                 = "osdisk-doc-status-production"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 64          # P6, in the free offer
    caching              = "ReadWrite" # Remote disk -> local host SSD (Azure-managed)
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [data.azurerm_user_assigned_identity.vm.id]
  }

  # Editing cloud-init.yml replaces the VM, but keeps the data disk
  custom_data = filebase64("${path.module}/cloud-init.yml")

  # Azure insists on a login, but nobody uses this one: port 22 is closed, and
  # the private key was deleted as soon as it was made.
  # Use Action Run Command for what you normally use SSH to do.
  admin_username = "azureuser"
  admin_ssh_key {
    username   = "azureuser"
    public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHYYTIHQ0LaedN/ywYJ8v12okLZKENy5CaRkCcK31ZqP discarded"
  }
}
