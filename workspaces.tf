module "workspaces" {
  source = "./modules/workspace"

  # for_each = { for key, item in yamldecode(file("./infra.yaml")) : key => item } # single file mode
  for_each = local.yaml_files # folder with files mode

  name           = each.key
  module_source  = each.value.source
  module_version = each.value.version
  module_vars    = try(each.value.variables, [])
  output         = try(each.value.output, null)
  target_dir     = var.targetdir

  module_providers  = try(each.value.providers, [])
  linked_workspaces = try(each.value.linked_workspaces, [])

  auto_apply = var.auto_apply

  provider_default_tags = {
    managed_by = var.tagging_policy.enabled ? "Terraform" : "terraform"
    owner      = var.tagging_policy.enabled ? "DasMetaTeam" : null
  }

  workspace = {
    org             = var.org
    directory       = var.rootdir
    agent_pool_name = try(each.value.agent_pool_name, null)
  }

  repo = {
    enabled        = var.git_enabled
    identifier     = "${var.git_org}/${var.git_repo}"
    oauth_token_id = local.oauth_token_id
    branch         = var.git_branch
    trigger_patterns = var.git_enabled && local.yaml_in_checkout ? [
      "/${local.vcs_yaml_directory}${each.key}.yaml",
      "/${join("/", concat(local.vcs_target_segments, [each.key]))}/**/*",
    ] : null
  }

  variable_sets    = try(each.value.variable_sets, [])
  variable_set_ids = concat(module.aws_credentials_variable_set[*].id, try(each.value.variable_set_ids, []))
}
