locals {
  name_specials_clean         = replace(var.name, "/[^a-zA-Z0-9_-]+/", "_")
  project_name_specials_clean = var.workspace.project != null ? replace(var.workspace.project, "/[^a-zA-Z0-9 _-]+/", "") : null
  effective_execution_mode    = var.workspace.agent_pool_name == null ? null : "agent"
  renderer_note               = "This file and its content are generated based on config, pleas check README.md for more details"
  renderer_provider_default_tags = {
    aws = {
      enabled             = true
      managed_by          = var.provider_default_tags.managed_by
      applied_from        = "terraform-cloud"
      workspace_tag_name  = "TerraformCloudWorkspace"
      workspace_tag_value = local.name_specials_clean
      extra_tags          = {}
    }
  }
  # The renderer's shared metadata overrides provider tags. Prepare the Owner
  # fallback here so explicit YAML values, including invalid ones, still win.
  renderer_provider_owner_overrides = {
    for index, provider in {
      for index, provider in var.module_providers : index => provider
      if provider.name == "aws" && var.provider_default_tags.owner != null
      } : index => {
      variables = merge(try(provider.variables, {}), {
        default_tags = merge(try(provider.variables.default_tags, {}), {
          tags = merge(
            { Owner = var.provider_default_tags.owner },
            try(provider.variables.default_tags.tags, {})
          )
        })
      })
    }
  }
  renderer_module_providers = [
    for index, provider in var.module_providers : merge(provider, try(local.renderer_provider_owner_overrides[index], {}))
  ]

  project_id = try(tfe_project.project[0].id, var.workspace.project_id)
}
