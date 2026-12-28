# Explicit workspace state access

A workspace owner needs to preserve a private workspace or a narrow consumer
allowlist across plans. Today the root module drops these settings from YAML
and the workspace module defaults to organization-wide sharing. The root also
attaches its default AWS variable set even to workspaces with separate credentials.

## Acceptance criteria

- Omitted fields preserve existing defaults and resource addresses.
- A workspace can deny broad sharing and list exactly the allowed workspace IDs.
  An explicit empty list allows no consumers. The plan rejects an allowlist
  combined with organization-wide access.
- An operator can exclude the default AWS set for one workspace without changing
  the set or explicit variable set assignments.
- These settings only affect workspace management. They must not alter the
  workload module, provider configuration or rendered input values.
- Test the public YAML path, the child module and legacy behavior without using
  credentials. Never apply to a live organization as part of these tests.
- An individual workspace may preserve a specific VCS branch. Other workspaces
  must continue to use the repository-wide branch selection.
- A workspace may choose local CLI execution with state retained in HCP.
  Leave existing execution modes and agent pool bindings alone by default.
  Reject a request for both local execution and an agent pool.

## Opt-in preservation of shared AWS credentials

An operator generating workspaces with temporary credentials must be able to
keep the four sensitive environment variables in an existing shared AWS set.
Preservation must keep the set, attachments, variable IDs and remote values
unchanged. The two region settings remain managed. Omitted options retain the
current behavior. A missing or non-sensitive protected variable must fail the
plan. A caller adopting this mode must provide explicit address moves.
