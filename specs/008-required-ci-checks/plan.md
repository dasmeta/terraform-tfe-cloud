# Required CI Checks Implementation Plan

> Use superpowers:subagent-driven-development for implementation and independent
> spec then quality review. User approved publishing the fix and finishing PR 39.

**Goal:** Satisfy existing branch protection through real validation and scanning.

**Architecture:** Add a workflow for root and workspace Terraform validation, with
explicit stable job names matching protection. Rename existing TFSEC job and remove
error suppression. Preserve existing test workflows and module interfaces.

**Tech stack:** GitHub Actions, Terraform 1.8.5, shared TFSEC action 4.2.0.

## Chunk 1: Restore checks

- [ ] Inspect shared TFSEC failure propagation before choosing minimal change.
- [ ] Create .github/workflows/terraform-validate.yaml for PR and main/master push.
  Use checkout v4, setup-terraform v3 (1.8.5, wrapper false), contents:read,
  init -backend=false -input=false and validate -no-color. Publish exact names:
  root check terraform-validate (/), workspace check terraform-validate.
- [ ] Modify .github/workflows/tfsec.yaml so job name is terraform-tfsec and
  continue-on-error is removed. Do not hide scanner errors or change exclusions.
- [ ] Run actionlint and local Terraform validate in both directories; verify diff.
- [ ] Independent spec and quality reviews; resolve material findings.
- [ ] Commit only scoped workflow/spec files, push current branch, inspect all CI.
- [ ] If approval remains valid, squash merge checked head preserving the existing
  full BREAKING CHANGE footer. Otherwise request the required review and report
  the remaining approval requirement accurately. Never bypass protection.

### Verified scanner correction

The legacy wrapper runs tfsec --soft-fail and upload-sarif@v2 failed in the
previous green job (masked by continue-on-error). Replace with checkout@v4,
aquasecurity/tfsec-action@v1.0.3 (version v1.28.14, SARIF output tfsec.sarif),
then github/codeql-action/upload-sarif@v3. Leave soft_fail input absent: even the
string false triggers --soft-fail in this action's entrypoint. Verify the local
scanner on this repository; actual CI must pass scanner and upload.
