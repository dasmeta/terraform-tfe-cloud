# terraform-tfe-cloud
The module allows to create terraform cloud standard and environment variables

## minimal example
```hcl
module "this" {
  source = "dasmeta/cloud/tfe//modules/variable-set"

  org       = "test-tf-cloud-org"
  name      = "test-variable-set"
  variables = [
   # your variables here
  ]
}
```

### Preserve a sensitive variable

For an existing variable with a separately managed value, use
`preserve_value = true`, `sensitive = true` and `value = null`. In the calling
configuration, move the specific `tfe_variable.this` instance to
`tfe_variable.preserved` with the same key. See the
[AWS migration example](../../examples/preserve-credentials). The protected
resource ignores value changes and prevents destruction. Terraform still
manages its metadata. Check that the plan proposes a move with no remote write.

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.3 |
| <a name="requirement_tfe"></a> [tfe](#requirement\_tfe) | ~> 0.40 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_tfe"></a> [tfe](#provider\_tfe) | ~> 0.40 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [tfe_variable.preserved](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/variable) | resource |
| [tfe_variable.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/variable) | resource |
| [tfe_variable_set.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/variable_set) | resource |
| [tfe_workspace_variable_set.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/workspace_variable_set) | resource |
| [tfe_variable_set.existing](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/data-sources/variable_set) | data source |
| [tfe_variables.existing](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/data-sources/variables) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_description"></a> [description](#input\_description) | Terraform cloud variable set description | `string` | `""` | no |
| <a name="input_global"></a> [global](#input\_global) | Whether the variable set is global(applies on all workspaces in org) or workspace specific | `bool` | `false` | no |
| <a name="input_name"></a> [name](#input\_name) | Terraform cloud variable set name | `string` | n/a | yes |
| <a name="input_org"></a> [org](#input\_org) | The terraform cloud organization name where variable set and variables will be created | `string` | n/a | yes |
| <a name="input_priority"></a> [priority](#input\_priority) | Whether the variables in this set can be over-written by more specific scopes including values set on the command line | `bool` | `false` | no |
| <a name="input_variables"></a> [variables](#input\_variables) | The list of variables/envs | <pre>list(object({<br/>    key            = string                # Variable name in HCP Terraform<br/>    value          = string                # Set to null when preserving an existing value<br/>    category       = string                # Terraform input (terraform) or environment variable (env)<br/>    description    = optional(string, "")  # Display description<br/>    hcl            = optional(bool, false) # Parse the input as HCL<br/>    sensitive      = optional(bool, false) # Restrict readback of the value<br/>    preserve_value = optional(bool, false) # Keep a sensitive value managed outside this configuration<br/>  }))</pre> | `[]` | no |
| <a name="input_workspace_ids"></a> [workspace\_ids](#input\_workspace\_ids) | The list of workspaces to attach variable set to | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_id"></a> [id](#output\_id) | n/a |
| <a name="output_name"></a> [name](#output\_name) | n/a |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
