mock_provider "local" {}
mock_provider "tfe" {}

run "preserve_shared_session" {
  command = plan
  override_module {
    target  = module.aws_credentials_variable_set[0]
    outputs = { id = "varset-0123456789abcdef" }
  }
  variables {
    org         = "example"
    token       = "fixture"
    git_enabled = false
    yamldir     = "./examples/workspace-access"
    aws = {
      preserve_credentials = true
      region               = "eu-central-1"
      default_region       = "eu-central-1"
    }
  }
  assert {
    condition = (
      toset([for item in local.aws_variables : item.key if item.preserve_value && item.value == null]) ==
      toset(["AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "AWS_SESSION_TOKEN", "AWS_SECURITY_TOKEN"]) &&
      length([for item in local.aws_variables : item if !item.preserve_value && item.value == "eu-central-1"]) == 2
    )
    error_message = "Preserve the four AWS credentials and continue to manage both regions."
  }
}

run "legacy_aws_management" {
  command = plan
  variables {
    org         = "example"
    token       = "fixture"
    git_enabled = false
    yamldir     = "./examples/workspace-access"
    aws         = { session_token = "synthetic" }
  }
  assert {
    condition = (
      alltrue([for item in local.aws_variables : !item.preserve_value]) &&
      one([for item in local.aws_variables : item.value if item.key == "AWS_SESSION_TOKEN"]) == "synthetic"
    )
    error_message = "The existing AWS behavior must remain the default."
  }
}

run "legacy_variable_addresses" {
  command = plan
  module { source = "./modules/variable-set" }
  variables {
    org  = "example"
    name = "example"
    variables = [
      { key = "AWS_SESSION_TOKEN", value = "synthetic", sensitive = true, category = "env" },
      { key = "AWS_REGION", value = "eu-central-1", category = "env" },
    ]
  }
  assert {
    condition = (
      length(tfe_variable.preserved) == 0 &&
      length(data.tfe_variables.existing) == 0 &&
      length(tfe_variable.this) == 2 &&
      tfe_variable.this["AWS_SESSION_TOKEN"].sensitive &&
      tfe_variable.this["AWS_REGION"].value == "eu-central-1"
    )
    error_message = "Legacy callers must keep the original addresses and need no additional data lookups."
  }
}

run "reject_missing" {
  command = plan
  module { source = "./modules/variable-set" }
  variables {
    org       = "example"
    name      = "example"
    variables = [{ key = "MISSING", value = null, sensitive = true, category = "env", preserve_value = true }]
  }
  expect_failures = [tfe_variable.preserved["MISSING"]]
}

run "reject_unprotected_input" {
  command = plan
  module { source = "./modules/variable-set" }
  variables {
    org       = "example"
    name      = "example"
    variables = [{ key = "EXAMPLE", value = null, sensitive = false, category = "env", preserve_value = true }]
  }
  expect_failures = [var.variables]
}

run "reject_disabled_set" {
  command = plan
  variables {
    org         = "example"
    token       = "fixture"
    git_enabled = false
    yamldir     = "./examples/workspace-access"
    aws         = { enabled = false, preserve_credentials = true }
  }
  expect_failures = [var.aws]
}
