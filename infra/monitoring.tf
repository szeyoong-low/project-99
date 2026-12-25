resource "azurerm_monitor_action_group" "owners" {
  name                = "ag-doc-status-owners"
  resource_group_name = data.azurerm_resource_group.production.name
  short_name          = "doc-status"

  arm_role_receiver {
    name                    = "owners"
    role_id                 = "8e3af657-a8ff-443c-a75c-2fe8c4bcb635" # Owner, the same in every tenant
    use_common_alert_schema = true
  }
}

resource "azurerm_monitor_metric_alert" "vm_unavailable" {
  name                = "alert-doc-status-vm-unavailable"
  resource_group_name = data.azurerm_resource_group.production.name
  scopes              = [azurerm_linux_virtual_machine.production.id]
  description         = "The VM was down in the last 5 minutes. Expected if a deploy has just replaced it."
  severity            = 1 # Lower = more severe
  frequency           = "PT1M"
  window_size         = "PT5M"

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "VmAvailabilityMetric" # 1 is up, 0 is down
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 1
  }

  action {
    action_group_id = azurerm_monitor_action_group.owners.id
  }
}

resource "azurerm_monitor_metric_alert" "vm_low_memory" {
  name                = "alert-doc-status-vm-low-memory"
  resource_group_name = data.azurerm_resource_group.production.name
  scopes              = [azurerm_linux_virtual_machine.production.id]
  description         = "Under 10% of the VM's memory is available. Check for OOM kills."
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M" # Long enough to ignore a deploy's short spike

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Available Memory Percentage"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 10
  }

  action {
    action_group_id = azurerm_monitor_action_group.owners.id
  }
}

resource "azurerm_monitor_metric_alert" "vm_low_cpu_credits" {
  name                = "alert-doc-status-vm-low-cpu-credits"
  resource_group_name = data.azurerm_resource_group.production.name
  scopes              = [azurerm_linux_virtual_machine.production.id]
  description         = "The VM has almost used up its CPU credits. At 0, Azure slows it to its baseline speed."
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "CPU Credits Remaining"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 30 # A new VM starts with about 60
  }

  action {
    action_group_id = azurerm_monitor_action_group.owners.id
  }
}
