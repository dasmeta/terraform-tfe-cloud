# Changelog

## [Unreleased]

### Added

- Existing shared AWS credentials can be protected from session changes with
  `aws.preserve_credentials` and four explicit, caller-owned address moves.
- Workspace YAML supports a per-workspace VCS branch and local CLI execution
  using HCP Terraform for state storage.
- Workspace YAML can restrict remote state access to specific HCP Terraform
  workspace IDs or explicitly allow no consumers.
- Individual workspaces can skip the default AWS variable set.

### Changed

- File rendering is independent of shared AWS credentials. Workspace attachments
  depend only on the variable set ID. By default, full plans still manage values.
- The workspace module now honors explicit execution modes. Check existing
  callers for an execution mode that conflicts with an agent pool.
