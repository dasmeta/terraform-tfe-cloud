variable "name" {
  type        = string
  description = "Terraform cloud variable set name"
}

variable "org" {
  type        = string
  description = "The terraform cloud organization name where variable set and variables will be created"
}

variable "description" {
  type        = string
  default     = ""
  description = "Terraform cloud variable set description"
}

variable "global" {
  type        = bool
  default     = false
  description = "Whether the variable set is global(applies on all workspaces in org) or workspace specific"
}

variable "priority" {
  type        = bool
  default     = false
  description = "Whether the variables in this set can be over-written by more specific scopes including values set on the command line"
}

variable "variables" {
  type = list(object({
    key            = string                # Variable name in HCP Terraform
    value          = string                # Set to null when preserving an existing value
    category       = string                # Terraform input (terraform) or environment variable (env)
    description    = optional(string, "")  # Display description
    hcl            = optional(bool, false) # Parse the input as HCL
    sensitive      = optional(bool, false) # Restrict readback of the value
    preserve_value = optional(bool, false) # Keep a sensitive value managed outside this configuration
  }))
  default     = []
  description = "The list of variables/envs"

  validation {
    condition = alltrue([
      for item in var.variables : !item.preserve_value || (item.sensitive && item.value == null)
    ])
    error_message = "Preserved variables require sensitive = true and value = null."
  }
}

variable "workspace_ids" {
  type        = list(string)
  default     = []
  description = "The list of workspaces to attach variable set to"
}
