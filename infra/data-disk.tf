# Prometheus's history and Caddy's certificates. It outlives the VM (ADR-0006).
resource "azurerm_managed_disk" "data" {
  name                 = "disk-doc-status-data"
  resource_group_name  = data.azurerm_resource_group.production.name
  location             = data.azurerm_resource_group.production.location
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 64 # P6, in the free offer

  lifecycle {
    prevent_destroy = true
  }
}

# No prevent_destroy here: a new VM needs a new attachment, so it would block
# every VM replacement. Destroying an attachment only detaches the disk.
resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  managed_disk_id    = azurerm_managed_disk.data.id
  virtual_machine_id = azurerm_linux_virtual_machine.production.id
  lun                = 0          # cloud-init.yml looks for the disk here
  caching            = "ReadOnly" # No write ahead from local SSD -> remote disk
}
