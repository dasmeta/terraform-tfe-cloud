locals {
  # Product names may contain underscores, so the flattened workspace name is
  # insufficient to recover the environment. Use the original YAML path.
  tagging_product_environments = {
    for path in keys(local.yaml_files) : replace(path, "/[^a-zA-Z0-9_-]+/", "_") => split("/", path)[2]
    if startswith(path, "2-products/") && length(split("/", path)) >= 4
  }
}

resource "tfe_policy" "tagging" {
  count = var.tagging_policy.enabled ? 1 : 0

  name         = "plat-002-required-tags"
  description  = "Required AWS Customer, ManageLevel, Environment, Owner and ManagedBy tags."
  organization = var.org
  kind         = "opa"
  query        = "data.dasmeta.tagging.deny"
  enforce_mode = var.tagging_policy.enforcement_mode
  policy = templatefile("${path.module}/policies/tagging.rego.tftpl", {
    configuration_json = jsonencode({
      organization         = var.org
      customer             = var.tagging_policy.customer
      environments         = sort(tolist(var.tagging_policy.environments))
      product_environments = local.tagging_product_environments
    })
  })
}

resource "tfe_policy_set" "tagging" {
  count = var.tagging_policy.enabled ? 1 : 0

  name                = "plat-002-tagging"
  description         = "AWS tagging checks for account, environment and product workspaces managed by this driver."
  organization        = var.org
  kind                = "opa"
  agent_enabled       = true
  policy_tool_version = var.tagging_policy.opa_version
  overridable         = false
  policy_ids          = [tfe_policy.tagging[0].id]
  # Deliberately omit global: the provider forbids combining it with workspace_ids.
  workspace_ids = [
    for path, workspace in module.workspaces : workspace.workspace_id
    if startswith(path, "0-accounts/") || startswith(path, "1-environments/") || startswith(path, "2-products/")
  ]
}

output "tagging_policy_id" {
  description = "Native tagging policy ID, or null when tagging_policy.enabled is false."
  value       = try(tfe_policy.tagging[0].id, null)
}

output "tagging_policy_set_id" {
  description = "Native tagging policy set ID, or null when tagging_policy.enabled is false."
  value       = try(tfe_policy_set.tagging[0].id, null)
}
