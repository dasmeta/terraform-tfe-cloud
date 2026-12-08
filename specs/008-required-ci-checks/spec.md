# Required CI check restoration

User approved restoring real Terraform validation checks and aligning TFSEC with
existing main-branch protection, then publishing and completing PR 39 if all merge
requirements are met. This continues the approved PR; use branch DMVP-11157.

## Requirements

- Publish exact check names terraform-validate and terraform-validate (/), from
  real credential-free Terraform init -backend=false and terraform validate.
- Validate root and modules/workspace independently with Terraform 1.8.5.
- Publish exact terraform-tfsec name; propagate scanner failures.
- Keep existing native mock tests and OPA CI intact. No changes to runtime module,
  tagging policy, customer repositories, or branch protection; no real apply/state.
- Verify actionlint and actual validation locally; inspect final CI on the pushed
  commit. Merge only the checked head with required approval and checks satisfied.

Investigation found the shared TFSEC action forces --soft-fail and uses a rejected
upload-sarif v2. Replace that wrapper in this repository with the official scanner
action (pinned scanner v1.28.14), hard failure propagation and supported SARIF v3
upload. Retain SARIF reporting permissions scoped to this job; skip upload for
fork PR read-only tokens. Do not add suppression/exclusions or bypass checks.
