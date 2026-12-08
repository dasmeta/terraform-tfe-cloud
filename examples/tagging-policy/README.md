# tagging-policy

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

No requirements.

## Providers

No providers.

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_terraform_cloud"></a> [terraform\_cloud](#module\_terraform\_cloud) | ../.. | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_customer_tag"></a> [customer\_tag](#input\_customer\_tag) | Required Customer tag value for this driver instance. | `string` | n/a | yes |
| <a name="input_organization"></a> [organization](#input\_organization) | Existing HCP Terraform organization name. | `string` | n/a | yes |
| <a name="input_tfe_token"></a> [tfe\_token](#input\_tfe\_token) | Token authorized for the driver's HCP Terraform resources. | `string` | n/a | yes |
| <a name="input_yaml_directory"></a> [yaml\_directory](#input\_yaml\_directory) | Path to the consuming infrastructure YAML directory. | `string` | n/a | yes |

## Outputs

No outputs.
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
