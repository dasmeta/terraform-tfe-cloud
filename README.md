# Why
We needed way to run terraform modules using yaml files as it is much simpler.

Debugging this driver or a setup that consumes it? See [AGENTS.md](./AGENTS.md)
for the symptom-to-cause table, validation recipes, and known traps.

## How
We have decided to use terraform cloud to execute terraform code.
We have decided that it is right to have workspace per module as we do not want giant module dependencies.
We have created terraform module that can parse yaml files, create workspaces and make TFC to execute code / modules.

Current implementation is very basic:
1. accepts module source/version, variables, dependencies and uses variables from other workspaces if allowed.

## Caveats
Modules does generate terraform code from yamls and sets up workspaces but since the code is not yet in git repository first run will fail.
After another apply is run from local and resulting code is committed to git repo it will pick up code and execute terraform plan/apply flow in terraform cloud.

## How to use
0. Create workspace in terraform cloud.
1. Create folders/sub-folders and place module yaml files in the folders. The folder names and yaml files name will be used to generate tf cloud workspace name, usually grouping by folders account/environment/product can be used.
2. Yaml files point to modules and provide terraform module standard attributes source/version/variables/providers, like done in tests/basic/example-infra folder
3. Supply variables to the module like done in basic tests
4. Terraform apply will create workspaces and code (by default in _terraform folder).
5. Commit/Push the code and TFC will pick up and apply changes as requested.

### VCS run triggers

For each YAML-managed workspace connected to VCS, the driver sets two run
trigger patterns. For example, `environments/dev/bucket.yaml` produces
`/environments/dev/bucket.yaml` and `/_terraform/environments/dev/bucket/**/*`.
A commit that changes either path can start that workspace's run.

`targetdir` is the local directory that corresponds to the repository-relative
`rootdir`. When the YAML directory is outside that checkout, Terraform Cloud
uses its default working-directory filter.

Commit YAML updates and regenerated Terraform files together so the triggered
run uses the updated configuration. Applying the driver also configures these
patterns on existing YAML-managed VCS workspaces, narrowing which repository
changes start their runs. This behavior applies independently of
`tagging_policy.enabled`, including when the tagging policy is disabled.

Shared-only changes, such as an `_.yaml` file or another shared configuration
path, do not match a workspace's YAML/generated-directory patterns. Regenerate
the affected workspaces and publish the changed generated files, or explicitly
trigger fresh runs for every affected workspace. A shared-only commit does not
automatically fan out to those workspaces.

## basic example
```hcl
module "cloud" {
  source  = "dasmeta/cloud/tfe"
  # version = "x.y.z" # check and set the version from terraform registry

  org   = "my-tf-cloud-org"
  token = "my-tf-cloud-token"
}

```

### Agent pool defaults and overrides

Workspace agent pool can be configured by name:
- per-workspace override: `workspace.agent_pool_name`
- group/shared default in YAML: `agent_pool: { name: <pool-name>, enabled: true }`

Precedence is workspace override first, then enabled group default, otherwise unset.

### Workspace settings precedence and defaults

- Workspace execution/affinity behavior is managed via workspace settings resources.
- If `workspace.agent_pool_name` is set, execution mode is treated as `agent`.
- If no explicit execution mode is provided and no agent pool is set, execution mode is left `null` (unset).
- Workspace-level settings take precedence over organization default settings.

### AWS variable set toggle

- `aws.enabled` controls whether the default AWS credentials variable set is created.
- Default behavior is preserved: if `aws.enabled` is omitted, it is treated as `true`.
- Set `aws.enabled = false` to skip creating the AWS credentials variable set.
- State migration for historical setups is handled via root `moved.tf` (`module.aws_credentials_variable_set` -> `module.aws_credentials_variable_set[0]`).

Default-enabled (legacy-compatible) example:
```hcl
aws = {
  variable_set_name = "aws_credentials"
  # enabled omitted -> true
}
```

Disabled example:
```hcl
aws = {
  enabled = false
}
```

## ToDo
1. Modify module to not create workspace immediately but only when code is committed (this might create issue with race condition, workspaces can be created but TFC might have had already tried to execute code).
2. There is an issue with some providers (more details in jira).
3. Get this repo be managed by terraform module manager terraform repo.
4. The aws integration is very tight and aws supposed as base/common provider, so that aws credentials tf cloud variable set being created automatically. Consider to have aws variable-set creations optional/configurable and support more providers.
5. When we have more aws account beside root like dev/prod we have to create separate variable sets with each accounts separate dedicated user. This makes it not possible to have custom managed access permissions for aws sso signed-in users. Find better solution.

## For module developers
1. To enable custom Git hooks for this repository, run the following command in your terminal
```bash
git config --global core.hooksPath ./githooks
```

## Release Notes
- version 2.5.3 brings several improvements
  - creates "tfe-token" variable set which can be attached to yaml module for tf cloud resource creation (like aws dev account env variable)
  -  new `variable_sets` yaml attribute which allows to attach variable set to module by nam. Previously only way to do this was `variable_set_ids` list with variable set ids. Old form still available but it is recommended to use new name list form of passing additional variable sets
  -  `linked_workspaces` yaml attribute can be completely removed as we have implemented auto-detection for this listing
  -  shared _.yaml config files ability based on yaml format anchor/alias ability, this allows to create reusable yaml configs like provider block configs in _.yaml files use in module that are in folder/subfolder where the file is created
<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.8 |
| <a name="requirement_deepmerge"></a> [deepmerge](#requirement\_deepmerge) | ~> 1.1 |
| <a name="requirement_tfe"></a> [tfe](#requirement\_tfe) | ~> 0.74 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_tfe"></a> [tfe](#provider\_tfe) | 0.82.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_aws_credentials_variable_set"></a> [aws\_credentials\_variable\_set](#module\_aws\_credentials\_variable\_set) | ./modules/variable-set | n/a |
| <a name="module_infra_yaml_loader"></a> [infra\_yaml\_loader](#module\_infra\_yaml\_loader) | dasmeta/generic/renderer//modules/infra-yaml-loader | 1.2.2 |
| <a name="module_tfe_token_variable_set"></a> [tfe\_token\_variable\_set](#module\_tfe\_token\_variable\_set) | ./modules/variable-set | n/a |
| <a name="module_workspaces"></a> [workspaces](#module\_workspaces) | ./modules/workspace | n/a |

## Resources

| Name | Type |
|------|------|
| [tfe_oauth_client.this](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/oauth_client) | resource |
| [tfe_policy.tagging](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/policy) | resource |
| [tfe_policy_set.tagging](https://registry.terraform.io/providers/hashicorp/tfe/latest/docs/resources/policy_set) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_auto_apply"></a> [auto\_apply](#input\_auto\_apply) | To have workspaces automatically apply after plan is done successfully. | `bool` | `false` | no |
| <a name="input_aws"></a> [aws](#input\_aws) | The aws env variables set used as default in all workspaces | <pre>object({<br/>    enabled           = optional(bool, true)                # Controls AWS credentials variable set creation<br/>    variable_set_name = optional(string, "aws_credentials") # Target AWS variable set name<br/>    access_key_id     = optional(string, "")                # AWS access key ID value<br/>    secret_access_key = optional(string, "")                # AWS secret access key value<br/>    session_token     = optional(string, "")                # AWS session token value<br/>    security_token    = optional(string, "")                # AWS security token value<br/>    default_region    = optional(string, "")                # AWS default region value<br/>    region            = optional(string, "")                # AWS region value<br/>  })</pre> | `{}` | no |
| <a name="input_git_branch"></a> [git\_branch](#input\_git\_branch) | The GitHub branch name; if null, the repo's default branch is used | `string` | `null` | no |
| <a name="input_git_enabled"></a> [git\_enabled](#input\_git\_enabled) | Whether to create tfe oauth connection with git repo | `bool` | `true` | no |
| <a name="input_git_oauth_client_name"></a> [git\_oauth\_client\_name](#input\_git\_oauth\_client\_name) | The name of tfe oauth connection with git repo | `string` | `"git-oauth-client"` | no |
| <a name="input_git_org"></a> [git\_org](#input\_git\_org) | The github org/owner name | `string` | `""` | no |
| <a name="input_git_provider"></a> [git\_provider](#input\_git\_provider) | The vsc(github, gitlab, ...) provider id | `string` | `"gitlab"` | no |
| <a name="input_git_repo"></a> [git\_repo](#input\_git\_repo) | The github repo name without org prefix | `string` | `""` | no |
| <a name="input_git_token"></a> [git\_token](#input\_git\_token) | The vsc(github, gitlab, ...) personal access token. TFC oauth token can be created manually or externally and oken supplied via this variable. | `string` | `""` | no |
| <a name="input_org"></a> [org](#input\_org) | The terraform cloud org name | `string` | n/a | yes |
| <a name="input_rootdir"></a> [rootdir](#input\_rootdir) | The directory on git repo where the workspaces creator main.tf file located | `string` | `"./_terraform/"` | no |
| <a name="input_tagging_policy"></a> [tagging\_policy](#input\_tagging\_policy) | Native OPA tagging policy for driver-managed account/environment/product workspaces, enabled and advisory by default. Customer is required unless explicitly disabled. | <pre>object({<br/>    enabled          = optional(bool, true)<br/>    customer         = optional(string)<br/>    environments     = optional(set(string), ["dev", "stage", "int", "prod", "pre-prod", "root"])<br/>    enforcement_mode = optional(string, "advisory")<br/>    opa_version      = optional(string, "1.7.1")<br/>  })</pre> | `{}` | no |
| <a name="input_targetdir"></a> [targetdir](#input\_targetdir) | The directory where tf cloud workspace corresponding workspaces will be created | `string` | `"./../_terraform/"` | no |
| <a name="input_tfe_token_variable_set"></a> [tfe\_token\_variable\_set](#input\_tfe\_token\_variable\_set) | The tfe token variable set configs, this token can be used for tfe provider auth in workspaces to create tfe resources like additional variable sets. | <pre>object({<br/>    enabled = optional(bool, true)<br/>    name    = optional(string, "tfe-token")<br/>  })</pre> | `{}` | no |
| <a name="input_token"></a> [token](#input\_token) | The terraform cloud token | `string` | n/a | yes |
| <a name="input_yamldir"></a> [yamldir](#input\_yamldir) | The directory where yamls located | `string` | `"."` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_tagging_policy_id"></a> [tagging\_policy\_id](#output\_tagging\_policy\_id) | Native tagging policy ID, or null when tagging\_policy.enabled is false. |
| <a name="output_tagging_policy_set_id"></a> [tagging\_policy\_set\_id](#output\_tagging\_policy\_set\_id) | Native tagging policy set ID, or null when tagging\_policy.enabled is false. |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->

## Managed AWS tagging policy: breaking upgrade

The native OPA policy is **enabled by default**. This is a breaking change for
existing consumers: every consuming repository must supply
`tagging_policy.customer` or explicitly set `tagging_policy = { enabled = false }`
before upgrading. Omitting both fails customer validation. The organization must
already exist; the driver uses its existing `org` input. Customer configuration
stays in the **consuming repository's Terraform module call**:

```hcl
module "terraform_cloud" {
  # Existing source, org, token and other driver settings...
  tagging_policy = {
    customer = "example-customer" # Required Customer tag value for this driver instance
  }
}
```

See [the complete module-call example](examples/tagging-policy/main.tf). The
feature defaults to enabled with advisory enforcement. When enabled,
Terraform manages `plat-002-required-tags` and its `plat-002-tagging` policy set
through native TFE resources. `tagging_policy_id` and `tagging_policy_set_id`
return their identifiers, or null while disabled. No organization is created.

Advisory failures report findings without blocking apply.
For blocking enforcement, explicitly set `enforcement_mode = "mandatory"`; the
organization must permit mandatory policies. Policy-set overrides are disabled.

| Setting inside `tagging_policy` | Default | Purpose |
|---|---|---|
| `enabled` | `true` | Create and attach the policy; set `false` to opt out |
| `customer` | `null` | Required nonempty `Customer` tag value when enabled |
| `environments` | `["dev", "stage", "int", "prod", "pre-prod", "root"]` | Allowed environment tokens; letters, digits and hyphens, starting with a letter or digit |
| `enforcement_mode` | `"advisory"` | OPA `advisory` or `mandatory`; advisory reports findings without blocking apply |
| `opa_version` | `"1.7.1"` | Explicit policy runtime version; `latest` is rejected |

The policy set uses agent policy evaluation, is not overridable, and is attached
only to workspace IDs created by this driver from loader paths beginning with
`0-accounts/`, `1-environments/` or `2-products/`. New eligible workspaces join on
a subsequent driver apply. Other driver paths and workspaces outside this module
are excluded. An empty eligible scope stays empty; the set is never made global.

Workspace names must follow
`<0-accounts|1-environments>_<environment>_<resource-path>` for account/environment
workspaces. Products use source paths
`2-products/<product>/<environment>/<resource-path>`, for example
`2-products/example/dev/bucket.yaml`. Their expected environment is derived from
the original loader path and stored in the policy configuration, so underscores
in product or resource names cannot shift the environment. Missing product source
context reports `PRODUCT_CONTEXT_CONFIGURATION_GAP` rather than passing.

The policy requires five scalar string tags. Lists below describe allowed values;
an actual tag value must be one string, never an array.

| Required tag | Expected value |
|---|---|
| `Customer` | Exact caller-supplied `tagging_policy.customer`, for example `example-customer` |
| `ManageLevel` | `account` for `0-accounts`, `environment` for `1-environments`, `product` for `2-products` |
| `Environment` | The source/workspace environment, also present in the configured allowed set |
| `Owner` | One of `CloudTeam`, `InfrastructureTeam`, `DasMetaTeam` (exact case) |
| `ManagedBy` | Exactly `Terraform` |

The default environment set is exactly `dev`, `stage`, `int`, `prod`, `pre-prod`
and `root`. A different allowed environment does not satisfy the workspace's
expected environment. An environment outside the configured set reports
`ENVIRONMENT_CONFIGURATION_GAP`; callers can override the set explicitly.
An additional `Account` tag is allowed but cannot satisfy `Customer`.

When the policy is enabled, generated AWS provider defaults use
`ManagedBy = "Terraform"`. The driver does not supply an `Owner` default.
Supply `Owner` explicitly in each AWS provider's YAML
`variables.default_tags.tags`, including aliases, or in the applicable resource
tags. Choose `CloudTeam`, `InfrastructureTeam` or `DasMetaTeam` according to the
resource's actual owner. Missing, empty or invalid owners remain visible for the
policy to report. Policy-disabled and standalone workspace defaults retain
`ManagedBy = "terraform"`; the standalone module's optional
`provider_default_tags.owner` input remains available for callers that explicitly
choose a fallback.

Supply `Customer`, `ManageLevel`, `Environment` and `Owner` in the consuming YAML's
provider `variables.default_tags.tags` (or resource tags). For example, an
environment workspace with an AWS provider can declare:

```yaml
providers:
  - name: aws
    version: "~> 5.0"
    variables:
      region: eu-central-1
      default_tags:
        tags:
          Customer: example-customer
          ManageLevel: environment
          Environment: dev
          Owner: CloudTeam
```

Resources that inherit these provider defaults receive all five required tags
when the policy is enabled, including the generated `ManagedBy = "Terraform"`.
Resource-level tags retain the AWS provider's normal precedence. Auto Scaling tag
blocks and single-tag resources still need their applicable policy adapter checks;
provider defaults do not guarantee those separate tag representations are complete.
The renderer's generated `ManagedBy` takes precedence over a YAML value; enabling
the policy aligns that generated value with the dictionary.

### Tag changes and staged rollout

Enabling the feature changes generated AWS provider defaults from
`ManagedBy = "terraform"` to `ManagedBy = "Terraform"`. `Owner` must be supplied
explicitly; enabling the policy does not infer or add it. Existing YAML provider
and resource `Owner` values are preserved. After the generated configuration is
published, subsequent workspace plans can show actual tag updates on affected
existing taggable AWS resources, including any explicit tags added during
adoption. Resource-level tags keep their normal provider precedence. Advisory
enforcement does not prevent or defer these tag updates; it only controls whether
policy findings block apply.

If a consumer already applied a version that supplied the automatic
`Owner = "DasMetaTeam"` fallback, set the intended `Owner` explicitly before
applying regenerated configuration. Otherwise, fresh workspace plans may remove
the inherited `Owner`, and the policy will report it missing. Existing explicit
YAML provider or resource `Owner` values continue to be preserved.

A driver plan may show replacement of a renderer `local_file` resource such as
`providers.tf`. That replacement rewrites a generated file; it does not by itself
mean an AWS resource will be replaced. Review each consuming workspace's fresh
plan to determine its infrastructure and tag changes.

Before retagging, review cost allocation and reporting, IAM/ABAC conditions, and
automation or filters that consume case-sensitive `ManagedBy = "terraform"` or
`Owner` values. Update those consumers for the intended tags before staging the
resource applies.

For a staged upgrade:

1. Before the first upgrade, set `tagging_policy = { enabled = false }` if policy
   adoption and tag changes must wait. This retains the legacy provider defaults
   (`ManagedBy = "terraform"`, no automatic `Owner`). Disabling a policy already
   managed by this module can delete its policy and policy-set resources; it is
   not a pause switch for existing enforcement. Review policy ownership and
   dependents and approve retirement before disabling an already managed policy.
2. Set `auto_apply = false` and apply that setting through the normal driver
   workflow before publishing generated changes, so workspace plans can be
   reviewed before infrastructure applies.
3. When ready to adopt, configure the customer and required YAML tags, choose any
   explicit `Owner` values, and enable the policy with advisory enforcement.
   Regenerate all Terraform files managed by the driver through the normal
   consumer workflow.
4. Publish the YAML and regenerated Terraform files together through the normal
   review and release flow. Review fresh plans workspace by workspace, including
   the actual tag changes. Shared-only configuration changes require changed
   generated files or explicit fresh runs as described under VCS run triggers.
5. Stage infrastructure applies after reviewing those plans. Move to mandatory
   enforcement or restore automatic applies only when the rollout is ready.

Publishing this module source alone does not regenerate or apply consuming
infrastructure.

Additional tags, including `aws-apn-id`, are optional and ignored. Existing
`aws-apn-id` values may remain; the policy does not require, validate or remove
them. The five required tags apply consistently across AWS services, including
IAM roles, CloudWatch alarms and event rules, normal tag maps, Auto Scaling tag
blocks and single-tag writes/removals.

The [policy template](policies/tagging.rego.tftpl) contains known taggable types
and explicit tagless configuration/association exceptions, including IAM access
keys, IAM account password policies, Identity Store groups and Scheduler schedules.
The confirmed tagless Security Hub account/action target/finding aggregator/standards subscription, Config recorder/status/delivery channel and Inspector2 enabler types are also excluded unless tag evidence appears.
IAM users, roles and managed policies still require tags. Nested Scheduler ECS task tags do not tag
the schedule itself. Unknown AWS resource
types with a complete tag map are checked against the same five-tag dictionary;
unknown tag schemas produce coverage gaps. This is a plan-time check, not an
inventory of existing AWS resources.

Checks include no-op resources and nested planned resources, prefer `tags_all`
over `tags`, and reject unknown required tag values. Pure resource deletions,
data sources and non-AWS resources are excluded. Auto Scaling tag blocks require
unique keys and `propagate_at_launch = true` for required tags; unknown set entries
report a coverage gap. `aws_ec2_tag` checks required tag writes/removals; live
writes report the inability to establish full target tagging coverage. Removing
an optional tag such as `aws-apn-id` produces no violation. Malformed input
and unsupported schemas report diagnostics rather than silently passing.

The HCP Terraform/Terraform Enterprise organization needs policy enforcement
entitlement, token permissions for policies, policy sets and workspace attachment,
and support for agent OPA policy evaluation at the selected runtime version.
OPA 1.7.1 is the tested default. An override must be available on the target
platform and compatible with Rego v1; the module validates the version's explicit
format, not runtime availability. Existing Terraform `~> 1.8` and TFE provider
`~> 0.74` constraints are unchanged. Terraform JSON-encodes configuration before
embedding it in Rego; no upload script or extra provider is needed.

For an existing manually managed policy/set, coordinate ownership before applying.
One handover option is to import both into the enabled module's addresses
`module.terraform_cloud.tfe_policy.tagging[0]` and
`module.terraform_cloud.tfe_policy_set.tagging[0]`, using the provider's
`<organization>/<policy-id>` and `<policy-set-id>` import identifiers respectively;
review the resulting plan. Alternatively, the partner can delete the old manual
set and policy before the consuming repository applies this module. That sequence
leaves an enforcement gap until the enabled driver apply creates the replacement.
Do not leave two independently managed copies attached. Publishing this source
alone does not update consumers: use a released version containing this feature
(or the reviewed local source), configure the customer value, and apply through the normal
consumer workflow. Disabling an already-managed feature plans removal of its
policy resources.

Credential-free local checks (OPA 1.7.1 must be installed):

```sh
terraform init -backend=false
terraform validate
terraform test -filter=tests/tagging-policy.tftest.hcl
python3 scripts/test-tagging-policy.py --opa /path/to/opa
```

The selected Terraform test uses mocked providers and overridden loader/workspace
modules, including a mock apply to verify computed IDs; it never calls HCP. Other
integration harnesses in `tests/` may create real resources and are not part of
this check. The Python runner renders with Terraform in an isolated empty
configuration, performs strict OPA checks, runs the regression suite and verifies
literal configuration escaping without customer plan files or credentials.
