# Implementation plan

Extend the existing driver under the repository constitution in
`.specify/memory/constitution.md` and the Terraform module standards. Keep the
current provider constraints and test against a local copy of the driver.
Consumers opting into credential preservation supply declarative address moves.
Verify these with plan-only checks before changing any state.

1. Pass explicit sharing settings from the loader in `workspaces.tf`. Respect
   a per-workspace opt-out from the default AWS set. Keep all existing addresses.
   Separate the renderer inputs from the variable set lookup. Reference only
   the set ID so that a workspace plan does not pull in credential updates.
2. Extend the grouped `workspace` input in `modules/workspace/variables.tf`.
   Use the existing `tfe_workspace_settings` in `modules/workspace/main.tf`.
   Reject broad sharing with a consumer list. Only manage project sharing when
   an explicit consumer list is provided.
3. Add plan-only tests and a generic example. Update the READMEs and add an
   Unreleased changelog entry for consumer lists and the AWS set opt-out.
   The interface is additive and needs no major upgrade guide.
4. The root currently passes one branch to every workspace, and the child
   does not honor local execution. Extend the existing grouped YAML options
   in `workspaces.tf`, reuse `repo.branch` and `workspace.execution_mode`, and
   validate conflicts in the child module. Update examples and mocked tests
   before checking an isolated management plan. No provider upgrade is needed.
   Local execution disables remote runs and requires credentials on the host.
5. The AWS wrapper currently forwards an operator's session to the generic
   variable set. Add an optional grouped AWS setting in `variables.tf` and
   `variable-sets.tf`. Reuse `modules/variable-set` with an optional per-variable
   flag and a separate resource with a static lifecycle. Check the existing set
   and sensitive keys before managing their metadata. Preserve both version
   floors and the default resource addresses. Include mocked tests, an adoption
   example and rollback guidance. Check the consumer's four explicit moves in
   a full plan. Stop for any credential write, deletion, or unexpected change.

## Risk and verification

Omitting access settings keeps the legacy default. Explicit lists replace prior
consumers. Removing the default AWS assignment can affect indexed attachments,
so verify the plan for any workspace with extra variable sets. Keep sharing and
credentials independent. Validate and format the module, run mocked tests, and
review a consumer plan with the local driver before publication. Check for no
workspace deletion, no expanded access and no unintended credential attachment.
