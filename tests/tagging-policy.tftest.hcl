# All resources and loader/workspace modules are mocked. Never use these fixtures
# in the integration harnesses: terraform test -filter=tests/tagging-policy.tftest.hcl
mock_provider "tfe" {}
mock_provider "local" {}

variables {
  org                    = "example-org"
  token                  = "test-token"
  git_enabled            = false
  aws                    = { enabled = false }
  tfe_token_variable_set = { enabled = false }
}

override_module {
  target = module.infra_yaml_loader
  outputs = {
    yaml_files = {
      "0-accounts/dev/account"               = { source = "example/account/aws", version = "1.0.0", variables = {} }
      "1-environments/dev/vpc"               = { source = "example/vpc/aws", version = "1.0.0", variables = {} }
      "1-environments/prod/new"              = { source = "example/vpc/aws", version = "1.0.0", variables = {} }
      "2-products/example/dev/app"           = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "2-products/example/prod/app"          = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "2-products/example/int/app"           = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "2-products/example/stage/app"         = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "2-products/example/pre-prod/app"      = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "2-products/example_prod_name/dev/app" = { source = "example/app/aws", version = "1.0.0", variables = {} }
      "other/1-environments/dev/vpc"         = { source = "example/vpc/aws", version = "1.0.0", variables = {} }
    }
  }
}
override_module {
  target  = module.workspaces["0-accounts/dev/account"]
  outputs = { workspace_id = "ws-account" }
}
override_module {
  target  = module.workspaces["1-environments/dev/vpc"]
  outputs = { workspace_id = "ws-dev" }
}
override_module {
  target  = module.workspaces["1-environments/prod/new"]
  outputs = { workspace_id = "ws-future" }
}
override_module {
  target  = module.workspaces["2-products/example/dev/app"]
  outputs = { workspace_id = "ws-product" }
}
override_module {
  target  = module.workspaces["2-products/example/prod/app"]
  outputs = { workspace_id = "ws-product-prod" }
}
override_module {
  target  = module.workspaces["2-products/example/int/app"]
  outputs = { workspace_id = "ws-product-int" }
}
override_module {
  target  = module.workspaces["2-products/example/stage/app"]
  outputs = { workspace_id = "ws-product-stage" }
}
override_module {
  target  = module.workspaces["2-products/example/pre-prod/app"]
  outputs = { workspace_id = "ws-product-pre-prod" }
}
override_module {
  target  = module.workspaces["2-products/example_prod_name/dev/app"]
  outputs = { workspace_id = "ws-product-complex" }
}
override_module {
  target  = module.workspaces["other/1-environments/dev/vpc"]
  outputs = { workspace_id = "ws-unmanaged" }
}

run "explicitly_disabled" {
  command = plan
  variables { tagging_policy = { enabled = false } }
  assert {
    condition     = length(tfe_policy.tagging) == 0 && length(tfe_policy_set.tagging) == 0 && output.tagging_policy_id == null && output.tagging_policy_set_id == null
    error_message = "Explicit opt-out must create no policy resources or identifiers and require no customer."
  }
}

run "enabled_advisory_by_default" {
  command = apply
  variables { tagging_policy = { customer = "example-customer" } }
  assert {
    condition     = tfe_policy.tagging[0].organization == var.org && tfe_policy_set.tagging[0].organization == var.org && tfe_policy.tagging[0].name == "plat-002-required-tags" && tfe_policy_set.tagging[0].name == "plat-002-tagging"
    error_message = "Policy resources must use the caller organization and stable generic names."
  }
  assert {
    condition     = tfe_policy.tagging[0].kind == "opa" && tfe_policy.tagging[0].query == "data.dasmeta.tagging.deny" && tfe_policy.tagging[0].enforce_mode == "advisory" && tfe_policy_set.tagging[0].kind == "opa" && tfe_policy_set.tagging[0].agent_enabled && tfe_policy_set.tagging[0].policy_tool_version == "1.7.1" && !tfe_policy_set.tagging[0].overridable
    error_message = "The default must use the native advisory OPA deny query and pinned agent runtime."
  }
  assert {
    condition     = toset(tfe_policy_set.tagging[0].workspace_ids) == toset(["ws-account", "ws-dev", "ws-future", "ws-product", "ws-product-prod", "ws-product-int", "ws-product-complex", "ws-product-stage", "ws-product-pre-prod"]) && tfe_policy_set.tagging[0].global == null
    error_message = "Attach account, environment and product workspaces, excluding misleading nested prefixes."
  }
  assert {
    condition     = toset(tfe_policy_set.tagging[0].policy_ids) == toset([tfe_policy.tagging[0].id]) && output.tagging_policy_id == tfe_policy.tagging[0].id && output.tagging_policy_set_id == tfe_policy_set.tagging[0].id
    error_message = "Policy membership and inspection outputs must use the managed identifiers."
  }
}

run "rendered_policy_has_five_keys_without_apn_configuration" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  assert {
    condition     = alltrue([for forbidden in ["apn", "APN", "pc:", "aws_backup_\")", "aws_cloudwatch_log_\")"] : !strcontains(tfe_policy.tagging[0].policy, forbidden)])
    error_message = "Rendered policy must contain no APN inputs, attribution IDs, mapping functions or service prefix mappings."
  }
  assert {
    condition     = strcontains(tfe_policy.tagging[0].policy, "required_keys := {\"Customer\", \"ManageLevel\", \"Environment\", \"Owner\", \"ManagedBy\"}")
    error_message = "The same five required keys must drive all tag adapters."
  }
}

run "product_environments_follow_source_paths" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  assert {
    condition = tomap(local.tagging_product_environments) == tomap({
      "2-products_example_dev_app"           = "dev"
      "2-products_example_prod_app"          = "prod"
      "2-products_example_int_app"           = "int"
      "2-products_example_stage_app"         = "stage"
      "2-products_example_pre-prod_app"      = "pre-prod"
      "2-products_example_prod_name_dev_app" = "dev"
    })
    error_message = "Derive product environments from loader paths, including product names containing underscores."
  }
  assert {
    condition     = strcontains(tfe_policy.tagging[0].policy, "product_environments") && strcontains(tfe_policy.tagging[0].policy, "2-products_example_prod_name_dev_app")
    error_message = "The native policy upload must include the generated product source context."
  }
}

run "enabled_without_eligible_workspaces" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  override_module {
    target  = module.infra_yaml_loader
    outputs = { yaml_files = {} }
  }
  assert {
    condition     = length(tfe_policy_set.tagging[0].workspace_ids) == 0 && tfe_policy_set.tagging[0].global == null
    error_message = "An empty scope must stay empty and never fall back to organization-wide enforcement."
  }
}

run "different_organization_and_options" {
  command = plan
  variables {
    org = "another-org"
    tagging_policy = {
      enabled          = true
      customer         = "another-customer"
      environments     = ["stage-2"]
      enforcement_mode = "mandatory"
      opa_version      = "1.8.0"
    }
  }
  assert {
    condition     = tfe_policy.tagging[0].organization == "another-org" && tfe_policy.tagging[0].enforce_mode == "mandatory" && tfe_policy_set.tagging[0].policy_tool_version == "1.8.0"
    error_message = "Caller-specific organization and supported explicit runtime/enforcement overrides must be honored."
  }
  assert {
    condition     = strcontains(tfe_policy.tagging[0].policy, "another-customer") && strcontains(tfe_policy.tagging[0].policy, "another-org") && strcontains(tfe_policy.tagging[0].policy, "stage-2")
    error_message = "The rendered policy must contain the configured organization, customer, environment."
  }
}

run "enabled_requires_customer" {
  command = plan
  variables { tagging_policy = { enabled = true } }
  expect_failures = [var.tagging_policy]
}
run "enabled_rejects_empty_customer" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "  " } }
  expect_failures = [var.tagging_policy]
}
run "rejects_empty_environments" {
  command = plan
  variables { tagging_policy = { customer = "example-customer", environments = [] } }
  expect_failures = [var.tagging_policy]
}
run "rejects_environment_separator" {
  command = plan
  variables { tagging_policy = { customer = "example-customer", environments = ["stage_dev"] } }
  expect_failures = [var.tagging_policy]
}
run "rejects_sentinel_mode" {
  command = plan
  variables { tagging_policy = { customer = "example-customer", enforcement_mode = "hard-mandatory" } }
  expect_failures = [var.tagging_policy]
}
run "rejects_unpinned_runtime" {
  command = plan
  variables { tagging_policy = { customer = "example-customer", opa_version = "latest" } }
  expect_failures = [var.tagging_policy]
}
run "rejects_environment_rewritten_by_workspace_naming" {
  command = plan
  variables { tagging_policy = { customer = "example-customer", environments = ["stage.2"] } }
  expect_failures = [var.tagging_policy]
}

run "default_environment_dictionary" {
  command = plan
  variables { tagging_policy = { customer = "example-customer" } }
  assert {
    condition     = var.tagging_policy.environments == toset(["dev", "stage", "int", "prod", "pre-prod", "root"])
    error_message = "Default environments must match the six approved values exactly."
  }
}

# Keep this workspace unoverridden so verbose mocked plans expose the real
# renderer's provider file content for enabled/disabled generation checks.
run "generated_tags_policy_disabled" {
  command = plan
  variables { tagging_policy = { enabled = false } }
  override_module {
    target = module.infra_yaml_loader
    outputs = {
      yaml_files = {
        "1-environments/root/generated-tags" = {
          source = "example/vpc/aws", version = "1.0.0", variables = {}
          providers = [{ name = "aws", version = "~> 5.0", variables = {
            region       = "eu-central-1"
            default_tags = { tags = { Customer = "example-customer", Owner = "CloudTeam" } }
          } }]
        }
      }
    }
  }
  assert {
    condition     = length(module.workspaces) == 1 && length(tfe_policy.tagging) == 0
    error_message = "Exercise generated provider content with the policy disabled and no remote resources."
  }
}

run "generated_tags_policy_enabled" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  override_module {
    target = module.infra_yaml_loader
    outputs = {
      yaml_files = {
        "1-environments/root/generated-tags" = {
          source = "example/vpc/aws", version = "1.0.0", variables = {}
          providers = [{ name = "aws", version = "~> 5.0", variables = {
            region       = "eu-central-1"
            default_tags = { tags = { Customer = "example-customer", Owner = "CloudTeam" } }
          } }]
        }
      }
    }
  }
  assert {
    condition     = length(module.workspaces) == 1 && length(tfe_policy.tagging) == 1 && length(tfe_policy_set.tagging[0].workspace_ids) == 1
    error_message = "Exercise generated provider content and policy attachment for the enabled opt-in."
  }
}

run "generated_owner_absent_enabled" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  override_module {
    target = module.infra_yaml_loader
    outputs = {
      yaml_files = {
        "1-environments/root/generated-owner" = {
          source = "example/vpc/aws", version = "1.0.0", variables = {}
          providers = [
            { name = "aws", version = "~> 5.0", variables = {
              region       = "eu-central-1"
              default_tags = { tags = { Customer = "example-customer", ManageLevel = "environment", Environment = "root" } }
            } },
            { name = "aws", alias = "virginia", version = "~> 5.0", variables = {
              region       = "us-east-1"
              default_tags = { tags = { Customer = "example-customer", ManageLevel = "environment", Environment = "root" } }
            } }
          ]
        }
      }
    }
  }
  assert {
    condition     = length(module.workspaces) == 1 && length(tfe_policy.tagging) == 1
    error_message = "Expose generated AWS providers and aliases without injecting Owner when policy is enabled."
  }
}

run "generated_owner_absent_disabled" {
  command = plan
  variables { tagging_policy = { enabled = false } }
  override_module {
    target = module.infra_yaml_loader
    outputs = {
      yaml_files = {
        "1-environments/root/generated-owner" = {
          source = "example/vpc/aws", version = "1.0.0", variables = {}
          providers = [{ name = "aws", version = "~> 5.0", variables = {
            region       = "eu-central-1"
            default_tags = { tags = { Customer = "example-customer" } }
          } }]
        }
      }
    }
  }
  assert {
    condition     = length(module.workspaces) == 1 && length(tfe_policy.tagging) == 0
    error_message = "Expose actual generated AWS tags without injecting Owner when policy is disabled."
  }
}

run "generated_owner_overrides_enabled" {
  command = plan
  variables { tagging_policy = { enabled = true, customer = "example-customer" } }
  override_module {
    target = module.infra_yaml_loader
    outputs = {
      yaml_files = {
        "1-environments/root/generated-owner" = {
          source = "example/vpc/aws", version = "1.0.0", variables = {}
          providers = [
            { name = "aws", version = "~> 5.0", variables = {
              region = "eu-central-1", default_tags = { tags = { Customer = "example-customer", Owner = "CloudTeam" } }
            } },
            { name = "aws", alias = "virginia", version = "~> 5.0", variables = {
              region = "us-east-1", default_tags = { tags = { Customer = "example-customer", Owner = "InfrastructureTeam", Service = "edge" } }
            } },
            { name = "aws", alias = "empty", version = "~> 5.0", variables = {
              region = "eu-west-1", default_tags = { tags = { Owner = "" } }
            } },
            { name = "kubernetes", version = "~> 2.0", variables = { host = "https://example.invalid" } }
          ]
        }
      }
    }
  }
  assert {
    condition     = length(module.workspaces) == 1 && length(tfe_policy.tagging) == 1
    error_message = "Expose explicit owners, AWS aliases and a non-AWS provider through the actual renderer."
  }
}

run "default_configuration_requires_customer" {
  command         = plan
  expect_failures = [var.tagging_policy]
}
