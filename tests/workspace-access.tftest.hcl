mock_provider "tfe" {}
mock_provider "local" {}

run "workspace_access_from_yaml" {
  command = plan
  variables {
    org         = "example"
    token       = "fixture"
    git_enabled = false
    git_branch  = "default-branch"
    yamldir     = "./examples/workspace-access"
  }
  assert {
    condition = (
      local.workspace_options["private"].git_branch == "release/example" &&
      local.workspace_options["private"].execution_mode == "local" &&
      local.workspace_options["legacy"].git_branch == "default-branch" &&
      local.workspace_options["legacy"].execution_mode == null
    )
    error_message = "Branch and execution overrides must apply only to the selected workspace."
  }
  assert {
    condition = (
      local.workspace_options["producer"].global_remote_state == false &&
      local.workspace_options["producer"].remote_state_consumer_ids[0] == "ws-0123456789abcdef" &&
      length(local.workspace_variable_set_ids["producer"]) == 1
    )
    error_message = "A restricted producer should keep its consumer and the default AWS set."
  }
  assert {
    condition = (
      local.workspace_options["private"].global_remote_state == false &&
      length(local.workspace_options["private"].remote_state_consumer_ids) == 0 &&
      length(local.workspace_variable_set_ids["private"]) == 0
    )
    error_message = "A private workspace must be able to opt out of sharing and the default AWS set."
  }
  assert {
    condition = (
      local.workspace_options["legacy"].global_remote_state &&
      local.workspace_options["legacy"].remote_state_consumer_ids == null &&
      length(local.workspace_variable_set_ids["legacy"]) == 1
    )
    error_message = "Existing YAML without workspace options must retain the original defaults."
  }
  assert {
    condition = (
      length(local.workspace_variable_set_ids["explicit-sets"]) == 1 &&
      local.workspace_variable_set_ids["explicit-sets"][0] == "varset-0123456789abcdef"
    )
    error_message = "Skipping the default AWS set must retain explicit variable sets."
  }
}

run "aws_disabled" {
  command = plan
  variables {
    org         = "example"
    token       = "fixture"
    git_enabled = false
    yamldir     = "./examples/workspace-access"
    aws         = { enabled = false }
  }
  assert {
    condition = (
      length(local.workspace_variable_set_ids["legacy"]) == 0 &&
      length(local.workspace_variable_set_ids["producer"]) == 0 &&
      local.workspace_variable_set_ids["explicit-sets"][0] == "varset-0123456789abcdef"
    )
    error_message = "Disabling the shared AWS set must retain only explicit assignments."
  }
}

run "legacy_defaults" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "legacy"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example" }
    repo           = { enabled = false }
    output         = {}
  }
  assert {
    condition     = tfe_workspace_settings.this.global_remote_state == true
    error_message = "Existing callers must keep the previous default."
  }
}

run "one_consumer" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "producer"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace = {
      org                       = "example"
      global_remote_state       = false
      remote_state_consumer_ids = ["ws-0123456789abcdef"]
    }
    repo   = { enabled = false }
    output = {}
  }
  assert {
    condition = (
      !tfe_workspace_settings.this.global_remote_state &&
      !tfe_workspace_settings.this.project_remote_state &&
      tfe_workspace_settings.this.remote_state_consumer_ids == toset(["ws-0123456789abcdef"])
    )
    error_message = "Only the configured consumer should have remote state access."
  }
}

run "no_consumers" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "private"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example", global_remote_state = false, remote_state_consumer_ids = [] }
    repo           = { enabled = false }
    output         = {}
  }
  assert {
    condition = (
      !tfe_workspace_settings.this.global_remote_state &&
      !tfe_workspace_settings.this.project_remote_state &&
      length(tfe_workspace_settings.this.remote_state_consumer_ids) == 0
    )
    error_message = "An empty allowlist must disable all state consumers."
  }
}

run "reject_global_with_allowlist" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "invalid"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example", remote_state_consumer_ids = ["ws-0123456789abcdef"] }
    repo           = { enabled = false }
    output         = {}
  }
  expect_failures = [var.workspace]
}

run "reject_consumer_name" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "invalid"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example", global_remote_state = false, remote_state_consumer_ids = ["example-name"] }
    repo           = { enabled = false }
    output         = {}
  }
  expect_failures = [var.workspace]
}

run "local_execution" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "local"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example", execution_mode = "local" }
    auto_apply     = true
    repo           = { enabled = false }
    output         = {}
  }
  assert {
    condition     = tfe_workspace_settings.this.execution_mode == "local" && !tfe_workspace_settings.this.auto_apply
    error_message = "A local workspace must use CLI execution and disable remote auto-apply."
  }
}

run "reject_local_with_agent" {
  command = plan
  module { source = "./modules/workspace" }
  variables {
    name           = "invalid"
    module_source  = "example/service/aws"
    module_version = "1.0.0"
    module_vars    = {}
    workspace      = { org = "example", execution_mode = "local", agent_pool_name = "example" }
    repo           = { enabled = false }
    output         = {}
  }
  expect_failures = [var.workspace]
}
