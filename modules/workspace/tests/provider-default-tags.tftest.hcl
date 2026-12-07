# TFE and file writes are mocked; only pure provider configuration is evaluated.
mock_provider "tfe" {}
mock_provider "local" {}

variables {
  name           = "1-environments/dev/vpc"
  module_source  = "example/vpc/aws"
  module_version = "1.0.0"
  module_vars    = {}
  output         = null
  workspace      = { org = "example-org", directory = "_terraform" }
  repo           = { enabled = false }
}

run "preserve_default_tags" {
  command = plan
  assert {
    condition = local.renderer_provider_default_tags.aws == {
      enabled             = true
      managed_by          = "terraform"
      applied_from        = "terraform-cloud"
      workspace_tag_name  = "TerraformCloudWorkspace"
      workspace_tag_value = "1-environments_dev_vpc"
      extra_tags          = {}
    }
    error_message = "Standalone and policy-disabled provider defaults must stay unchanged."
  }
}

run "approved_managed_by_case" {
  command = plan
  variables { provider_default_tags = { managed_by = "Terraform" } }
  assert {
    condition = local.renderer_provider_default_tags.aws == {
      enabled             = true
      managed_by          = "Terraform"
      applied_from        = "terraform-cloud"
      workspace_tag_name  = "TerraformCloudWorkspace"
      workspace_tag_value = "1-environments_dev_vpc"
      extra_tags          = {}
    }
    error_message = "The grouped override must change only the ManagedBy value passed to the renderer."
  }
}

run "owner_fallback_preserves_provider_configuration" {
  command = plan
  variables {
    provider_default_tags = { managed_by = "Terraform", owner = "DasMetaTeam" }
    module_providers = [
      { name = "aws", version = "~> 5.0", source = "hashicorp/aws", variables = {
        region = "eu-central-1", default_tags = { tags = { Customer = "example-customer" } }
      } },
      { name = "aws", alias = "virginia", version = "~> 5.0", variables = {
        region = "us-east-1", default_tags = { tags = { Owner = "CloudTeam", Service = "edge" } }
      } },
      { name = "aws", alias = "infrastructure", variables = {
        region = "eu-west-1", default_tags = { tags = { Owner = "InfrastructureTeam" } }
      } },
      { name = "aws", alias = "bare" },
      { name = "kubernetes", version = "~> 2.0", variables = { host = "https://example.invalid" } }
    ]
  }
  assert {
    condition     = local.renderer_module_providers[0].variables.default_tags.tags.Owner == "DasMetaTeam" && local.renderer_module_providers[3].variables.default_tags.tags.Owner == "DasMetaTeam"
    error_message = "Missing Owner must default on each AWS provider, including providers without variables."
  }
  assert {
    condition     = local.renderer_module_providers[1].variables.default_tags.tags.Owner == "CloudTeam" && local.renderer_module_providers[2].variables.default_tags.tags.Owner == "InfrastructureTeam"
    error_message = "Explicit owners must win independently for every AWS alias."
  }
  assert {
    condition     = local.renderer_module_providers[0].source == "hashicorp/aws" && local.renderer_module_providers[0].version == "~> 5.0" && local.renderer_module_providers[0].variables.region == "eu-central-1" && local.renderer_module_providers[0].variables.default_tags.tags.Customer == "example-customer" && local.renderer_module_providers[1].variables.default_tags.tags.Service == "edge" && local.renderer_module_providers[4] == var.module_providers[4] && local.renderer_provider_default_tags.aws.extra_tags == {}
    error_message = "Preserve provider fields and tags, leave non-AWS providers unchanged, and keep Owner out of forced renderer metadata."
  }
}

run "explicit_invalid_owner_remains_visible" {
  command = plan
  variables {
    provider_default_tags = { owner = "DasMetaTeam" }
    module_providers = [
      { name = "aws", version = "~> 5.0", variables = { default_tags = { tags = { Owner = "" } } } },
      { name = "aws", alias = "invalid", variables = { default_tags = { tags = { Owner = "cloudteam" } } } },
      { name = "aws", alias = "null", variables = { default_tags = { tags = { Owner = null } } } },
      { name = "aws", alias = "list", variables = { default_tags = { tags = { Owner = ["CloudTeam"] } } } }
    ]
  }
  assert {
    condition     = local.renderer_module_providers[0].variables.default_tags.tags.Owner == "" && local.renderer_module_providers[1].variables.default_tags.tags.Owner == "cloudteam" && local.renderer_module_providers[2].variables.default_tags.tags.Owner == null && local.renderer_module_providers[3].variables.default_tags.tags.Owner == ["CloudTeam"]
    error_message = "An explicit invalid, empty, null or non-scalar Owner must reach the policy unchanged."
  }
}

run "standalone_has_no_owner_fallback" {
  command = plan
  variables {
    module_providers = [
      { name = "aws", version = "~> 5.0", variables = { region = "eu-central-1", default_tags = { tags = { Customer = "example-customer" } } } },
      { name = "aws", alias = "bare" },
      { name = "kubernetes", version = "~> 2.0", variables = { host = "https://example.invalid" } }
    ]
  }
  assert {
    condition     = local.renderer_module_providers == var.module_providers
    error_message = "Standalone provider inputs must remain unchanged when the optional Owner default is absent."
  }
}

run "standalone_preserves_non_aws_nonmap_default_tags" {
  command = plan
  variables {
    module_providers = [
      { name = "aws", version = "~> 5.0", variables = {
        region = "eu-central-1", default_tags = ["x"]
      } },
      { name = "kubernetes", version = "~> 2.0", variables = {
        host = "https://example.invalid", default_tags = ["x"]
      } }
    ]
  }
  assert {
    condition     = local.renderer_module_providers == var.module_providers
    error_message = "An absent Owner fallback must leave AWS and non-AWS provider settings unchanged, including non-map default_tags."
  }
}

run "enabled_preserves_non_aws_nonmap_default_tags" {
  command = plan
  variables {
    provider_default_tags = { owner = "DasMetaTeam" }
    module_providers = [
      { name = "aws", version = "~> 5.0", variables = { region = "eu-central-1" } },
      { name = "kubernetes", version = "~> 2.0", variables = {
        host = "https://example.invalid", default_tags = ["x"]
      } }
    ]
  }
  assert {
    condition     = local.renderer_module_providers[1] == var.module_providers[1] && local.renderer_module_providers[0].variables.default_tags.tags.Owner == "DasMetaTeam"
    error_message = "Enabled Owner fallback must inspect only AWS settings and preserve unrelated non-map default_tags on other providers."
  }
}
