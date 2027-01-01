# --- Key Vault: the locked box for passwords ---

# Who am I? (the account that runs Terraform)
data "azurerm_client_config" "me" {}

# The box
resource "azurerm_key_vault" "main" {
  name                       = "kv-azu-platform-2440"
  resource_group_name        = azurerm_resource_group.platform.name
  location                   = azurerm_resource_group.platform.location
  tenant_id                  = data.azurerm_client_config.me.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true # access with roles
  soft_delete_retention_days = 7    # a deleted box can be recovered for 7 days

  # The list at the door: everyone is blocked, except my subnet and my Mac
  network_acls {
    default_action             = "Deny"
    bypass                     = "AzureServices" # trusted Microsoft services may pass
    virtual_network_subnet_ids = [azurerm_subnet.nodes.id]
    ip_rules                   = ["${var.my_ip}/32"]
  }
}

# Me: create, read and delete secrets
resource "azurerm_role_assignment" "me_secrets" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.me.object_id
}

# The 2 workers: only read secrets, with their Managed Identity
resource "azurerm_role_assignment" "workers_secrets" {
  for_each             = toset(["vm-worker-1", "vm-worker-2"])
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.vm[each.key].identity[0].principal_id
}
