# Adopt existing shared credentials

Use this only for a set already managed in the calling configuration. Verify
the four variable addresses in the current state and check that each is marked
sensitive in HCP Terraform. Preserve the existing name and region settings.
Choose a released driver that supports this option.

Update the AWS argument of the existing driver call.

```hcl
aws = {
  preserve_credentials = true
  region               = var.region
  default_region       = var.default_region
}
```

Add these moves in the calling root. Substitute the actual driver module name
for `cloud`. The moves must accompany the flag because each caller opts in
independently.

```hcl
moved {
  from = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.this["AWS_ACCESS_KEY_ID"]
  to   = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.preserved["AWS_ACCESS_KEY_ID"]
}

moved {
  from = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.this["AWS_SECRET_ACCESS_KEY"]
  to   = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.preserved["AWS_SECRET_ACCESS_KEY"]
}

moved {
  from = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.this["AWS_SECURITY_TOKEN"]
  to   = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.preserved["AWS_SECURITY_TOKEN"]
}

moved {
  from = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.this["AWS_SESSION_TOKEN"]
  to   = module.cloud.module.aws_credentials_variable_set[0].tfe_variable.preserved["AWS_SESSION_TOKEN"]
}
```

Run a full plan. Expect four address moves and no variable or attachment
changes from this migration. A missing or non-sensitive variable requires
investigation. Stop if Terraform proposes creation, replacement, modification
or deletion of any shared credential.

Keep the moves for existing state upgrades. Before switching management back,
prepare a separate reviewed change with the inverse moves in place of the
originals, disable preservation and provide the intended managed values.
Review updates with the credential owner. A temporary operator session is
unsuitable for a shared set.
