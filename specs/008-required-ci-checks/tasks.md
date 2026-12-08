# Tasks

- [x] T001 Inspect shared action and implement required-name workflow fixes.
- [x] T002 Validate locally; complete spec and quality review.
- [ ] T003 Commit and push approved CI fix; inspect all PR checks.
- [ ] T004 Merge reviewed, green head when GitHub permits; verify merged state.

Validation: root and workspace terraform validate passed with Terraform 1.8.5.
Both workflows passed actionlint 1.7.7 and git diff --check. Official TFSEC v1.28.14
Darwin binary checksum verified; real scanner exited 0 with SARIF result count 0.
Independent spec and quality reviews approved; no material issues. Native provider
IPC needs escalated execution locally; sandbox-only startup failures are known.
