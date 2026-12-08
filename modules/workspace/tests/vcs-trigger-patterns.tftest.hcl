mock_provider "tfe" {}
mock_provider "local" {}

variables {
  name           = "environments/dev/bucket"
  module_source  = "dasmeta/s3/aws"
  module_version = "1.1.0"
  module_vars    = {}
  output         = null
  workspace      = { org = "example", directory = "_terraform" }
}

run "vcs_trigger_patterns" {
  command = plan

  variables {
    repo = {
      identifier     = "example/infrastructure"
      oauth_token_id = "ot-placeholder"
      trigger_patterns = [
        "/environments/dev/bucket.yaml",
        "/_terraform/environments/dev/bucket/**/*",
      ]
    }
  }

  assert {
    condition = tfe_workspace.this.trigger_patterns == tolist([
      "/environments/dev/bucket.yaml",
      "/_terraform/environments/dev/bucket/**/*",
    ])
    error_message = "The workspace must use both repository-relative trigger patterns."
  }

  assert {
    condition     = tfe_workspace.this.file_triggers_enabled
    error_message = "The workspace must filter VCS runs by the changed files."
  }
}

run "without_vcs" {
  command = plan

  variables {
    repo = {
      enabled          = false
      trigger_patterns = ["/environments/dev/bucket.yaml"]
    }
  }

  assert {
    condition     = tfe_workspace.this.trigger_patterns == null
    error_message = "A workspace without VCS must have no trigger patterns."
  }
}

run "tag_based_vcs" {
  command = plan

  variables {
    repo = {
      identifier     = "example/infrastructure"
      oauth_token_id = "ot-placeholder"
      tags_regex     = "^v"
    }
  }

  assert {
    condition     = tfe_workspace.this.trigger_patterns == null && tfe_workspace.this.vcs_repo[0].tags_regex == "^v"
    error_message = "Tag-based workspaces must keep their tag trigger."
  }
}
