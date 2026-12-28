resource "tfe_variable_set" "this" {
  name         = var.name
  description  = var.description
  global       = var.global
  organization = var.org
  priority     = var.priority
}

locals {
  variables_by_key = { for item in var.variables : item.key => item }
  preserved        = { for key, item in local.variables_by_key : key => item if item.preserve_value }
}

resource "tfe_variable" "this" {
  for_each = { for key, item in local.variables_by_key : key => item if !item.preserve_value }

  key             = each.value.key
  value           = each.value.value
  category        = each.value.category
  description     = each.value.description
  hcl             = each.value.hcl
  sensitive       = each.value.sensitive
  variable_set_id = tfe_variable_set.this.id
}

# Look up the existing set by name so a missing set fails during planning.
data "tfe_variable_set" "existing" {
  count        = length(local.preserved) > 0 ? 1 : 0
  organization = var.org
  name         = var.name
}

data "tfe_variables" "existing" {
  count           = length(local.preserved) > 0 ? 1 : 0
  variable_set_id = data.tfe_variable_set.existing[0].id
}

# A separate address keeps the static lifecycle limited to explicit opt-ins.
resource "tfe_variable" "preserved" {
  for_each = local.preserved

  key             = each.key
  category        = each.value.category
  description     = each.value.description
  hcl             = each.value.hcl
  sensitive       = true
  variable_set_id = tfe_variable_set.this.id

  lifecycle {
    ignore_changes  = [value]
    prevent_destroy = true

    precondition {
      condition = anytrue([
        for entry in data.tfe_variables.existing[0].variables :
        entry.name == each.key && entry.category == each.value.category && entry.sensitive
      ])
      error_message = "The requested variable must already exist in this set with the same category and be sensitive."
    }
  }
}

resource "tfe_workspace_variable_set" "this" {
  for_each = { for workspace in var.workspace_ids : workspace => workspace }

  workspace_id    = each.value
  variable_set_id = tfe_variable_set.this.id
}
