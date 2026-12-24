resource "azurerm_data_protection_backup_vault" "production" {
  name                = "bvault-doc-status-production"
  resource_group_name = data.azurerm_resource_group.production.name
  location            = data.azurerm_resource_group.production.location
  datastore_type      = "VaultStore"
  redundancy          = "LocallyRedundant"

  identity {
    type = "SystemAssigned"
  }
}

# Only an Owner can create these two roles, so the first `apply` is run from a
# laptop: the deploy identity can't assign roles.
# https://learn.microsoft.com/en-us/azure/backup/backup-managed-disks
resource "azurerm_role_assignment" "backup_read_disk" {
  scope                = azurerm_managed_disk.data.id
  role_definition_name = "Disk Backup Reader"
  principal_id         = azurerm_data_protection_backup_vault.production.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "backup_write_snapshots" {
  scope                = data.azurerm_resource_group.bootstrap.id
  role_definition_name = "Disk Snapshot Contributor"
  principal_id         = azurerm_data_protection_backup_vault.production.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_data_protection_backup_policy_disk" "daily" {
  name                            = "bkpol-doc-status-daily"
  vault_id                        = azurerm_data_protection_backup_vault.production.id
  backup_repeating_time_intervals = ["R/2026-12-25T03:00:00+00:00/P1D"]
  default_retention_duration      = "P14D"
}

resource "azurerm_data_protection_backup_instance_disk" "data" {
  name             = "disk-doc-status-data"
  location         = azurerm_data_protection_backup_vault.production.location
  vault_id         = azurerm_data_protection_backup_vault.production.id
  disk_id          = azurerm_managed_disk.data.id
  backup_policy_id = azurerm_data_protection_backup_policy_disk.daily.id

  # Not the disk's own group, so the snapshots survive the stack (ADR-0006)
  snapshot_resource_group_name = data.azurerm_resource_group.bootstrap.name

  # New roles can take up to 30 minutes to work. If this fails on permissions
  # in the first `apply`, wait and apply again.
  depends_on = [
    azurerm_role_assignment.backup_read_disk,
    azurerm_role_assignment.backup_write_snapshots,
  ]
}
