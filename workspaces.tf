locals {
  workspace_options = {
    for path, config in local.yaml_files : path => {
      git_branch                = try(config.workspace.git_branch, var.git_branch)
      execution_mode            = try(config.workspace.execution_mode, null)
      global_remote_state       = try(config.workspace.global_remote_state, true)
      remote_state_consumer_ids = try(config.workspace.remote_state_consumer_ids, null)
    }
  }

  # Keep rendering independent of credential values. The attachment needs only the set ID.
  workspace_variable_set_ids = {
    for path, config in local.yaml_files : path => concat(
      var.aws.enabled && try(config.workspace.attach_aws_credentials, true) ? [module.aws_credentials_variable_set[0].id] : [],
      try(config.variable_set_ids, [])
    )
  }
}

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

  workspace = {
    org                       = var.org
    directory                 = var.rootdir
    agent_pool_name           = try(each.value.workspace.agent_pool_name, each.value.agent_pool_name, null)
    execution_mode            = local.workspace_options[each.key].execution_mode
    global_remote_state       = local.workspace_options[each.key].global_remote_state
    remote_state_consumer_ids = local.workspace_options[each.key].remote_state_consumer_ids
  }

  repo = {
    enabled        = var.git_enabled
    identifier     = "${var.git_org}/${var.git_repo}"
    oauth_token_id = local.oauth_token_id
    branch         = local.workspace_options[each.key].git_branch
  }

  variable_sets    = try(each.value.variable_sets, [])
  variable_set_ids = local.workspace_variable_set_ids[each.key]
}
