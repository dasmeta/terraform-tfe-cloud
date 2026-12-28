# terraform-tfe-cloud
The module allows to generate terraform setups in folders and push/link them with terraform cloud workspace, for examples look into "./tests" folder

## minimal example
```hcl
module "this" {
  source = "dasmeta/cloud/tfe"

  name           = "0-my-dns-setup"
  module_source  = "dasmeta/dns/aws"
  module_version = "1.0.0"
  module_vars = {
    zone_name   = dev.example.com
    create_zone = true
    records     = []
  }
}
```

to enable pre commit hooks run:
```sh
git config core.hooksPath githooks
```

### State consumers

Set `workspace.global_remote_state = false` and pass an explicit set of HCP
workspace IDs as `workspace.remote_state_consumer_ids` to disable project-wide
sharing and allow only those consumers. An empty set denies all consumers.
The default leaves the consumer list unmanaged and enables organization-wide sharing.

### Local execution

Set `workspace.execution_mode = "local"` for CLI runs that store state in HCP.
Provide credentials on the CLI host. Local execution disables remote auto-apply
and cannot use an agent pool. Use `"remote"` to return to hosted execution.

### Agent pool assignment

You can assign a managed workspace to a Terraform Cloud agent pool by passing
`workspace.agent_pool_name`. The module resolves the pool by name in the
workspace organization and applies affinity in `tfe_workspace_settings`.

### Workspace settings migration notes

- Deprecated direct workspace execution/affinity controls are no longer relied on.
- Effective execution behavior is managed through `tfe_workspace_settings`.
- If `workspace.agent_pool_name` is set, execution mode is forced to `agent`.
- If execution mode is omitted and no agent pool is set, execution mode is left `null` (unset).

In root/module wiring, a common pattern is:
- group-level default: `agent_pool = { name = "...", enabled = true }`
- workspace-level override: `workspace.agent_pool_name = "..."`

If `workspace.agent_pool_name` is set but empty, validation fails fast.
If a non-empty name does not exist in the organization, apply fails during
agent-pool lookup.
<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.8 |
| <a name="requirement_tfe"></a> [tfe](#requirement\_tfe) | ~> 0.74 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_tfe"></a> [tfe](#provider\_tfe) | ~> 0.74 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_renderer"></a> [renderer](#module\_renderer) | dasmeta/generic/renderer | 1.2.2 |

## Resources

| Name | Type |
|------|------|
| [tfe_project.project](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/project) | resource |
| [tfe_workspace.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/workspace) | resource |
| [tfe_workspace_settings.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/workspace_settings) | resource |
| [tfe_workspace_variable_set.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/workspace_variable_set) | resource |
| [tfe_agent_pool.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/data-sources/agent_pool) | data source |
| [tfe_variable_set.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/data-sources/variable_set) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_auto_apply"></a> [auto\_apply](#input\_auto\_apply) | To have workspaces automatically apply after plan is done successfully. | `bool` | `false` | no |
| <a name="input_linked_workspaces"></a> [linked\_workspaces](#input\_linked\_workspaces) | The list of workspaces from where we can pull outputs and use in our module variables | `list(string)` | `[]` | no |
| <a name="input_module_providers"></a> [module\_providers](#input\_module\_providers) | The list of providers to add in providers.tf | `any` | `[]` | no |
| <a name="input_module_source"></a> [module\_source](#input\_module\_source) | The module source | `string` | n/a | yes |
| <a name="input_module_vars"></a> [module\_vars](#input\_module\_vars) | The module variables | `any` | `{}` | no |
| <a name="input_module_version"></a> [module\_version](#input\_module\_version) | The module version | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | module/repo-folder/workspace name and unique identifier | `string` | n/a | yes |
| <a name="input_output"></a> [output](#input\_output) | The module output | `any` | `[]` | no |
| <a name="input_repo"></a> [repo](#input\_repo) | git/vcs repository configurations | <pre>object({<br/>    enabled            = optional(bool, true)    # whether git/vcs linking enabled<br/>    identifier         = optional(string, null)  # <organization>/<repository> format repo identifier<br/>    branch             = optional(string, null)  # will default to repo default branch if not set<br/>    ingress_submodules = optional(string, false) # whether to fetch submodules a]when cloning vcs<br/>    oauth_token_id     = optional(string, null)  # the auth token generated by resource tfe_oauth_client<br/>    tags_regex         = optional(string, null)  # regular expression used to trigger Workspace run for matching Git tags<br/>  })</pre> | `null` | no |
| <a name="input_target_dir"></a> [target\_dir](#input\_target\_dir) | The directory where new module folder will be created, this will be terraform project repository root url | `string` | `"./"` | no |
| <a name="input_terraform_backend"></a> [terraform\_backend](#input\_terraform\_backend) | Allows to set terraform backend configurations | <pre>object({<br/>    name    = string<br/>    configs = optional(any, {})<br/>  })</pre> | <pre>{<br/>  "configs": null,<br/>  "name": null<br/>}</pre> | no |
| <a name="input_terraform_version"></a> [terraform\_version](#input\_terraform\_version) | The required\_version variable value for terraform{} block in versions.tf | `string` | `">= 1.3.0"` | no |
| <a name="input_variable_set_ids"></a> [variable\_set\_ids](#input\_variable\_set\_ids) | The list of variable set ids to attach to workspace TODO: for backward compatibility we keep both variable\_set\_ids and variable\_sets, but variable\_sets is the preferred way to attach variable sets to workspace, it is supposed variable\_set\_ids will be removed | `list(string)` | `[]` | no |
| <a name="input_variable_sets"></a> [variable\_sets](#input\_variable\_sets) | The list of variable set names to attach to workspace. TODO: for backward compatibility we keep both variable\_set\_ids and variable\_sets, but variable\_sets is the preferred way to attach variable sets to workspace, it is supposed variable\_set\_ids will be removed | `list(string)` | `[]` | no |
| <a name="input_workspace"></a> [workspace](#input\_workspace) | Terraform cloud workspace configurations | <pre>object({<br/>    org                       = string<br/>    tags                      = optional(list(string), null)<br/>    description               = optional(string, null)<br/>    directory                 = optional(string, "./") # this seems supposed to be the root directory of git repo<br/>    global_remote_state       = optional(bool, true)   # Legacy default grants organization-wide state access.<br/>    remote_state_consumer_ids = optional(set(string))  # Explicit workspace IDs, or [] to deny all consumers.<br/>    project                   = optional(string, null) # name of the project to be created and where the workspace should be created<br/>    project_id                = optional(string, null) # ID of the project which already exists, if none of project and project_id is provided Default Project is used for storing workspaces<br/>    agent_pool_name           = optional(string, null) # name of the agent pool to be used for the workspace<br/>    execution_mode            = optional(string, null) # Local or remote execution. An agent pool selects agent mode.<br/>  })</pre> | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_project_id"></a> [project\_id](#output\_project\_id) | The ID of terraform cloud project |
| <a name="output_workspace_id"></a> [workspace\_id](#output\_workspace\_id) | The ID of created terraform cloud workspace |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
