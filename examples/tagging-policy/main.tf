# Add tagging_policy to the driver module call in the consuming repository.
# Supply the customer label through that repository's inputs.
module "terraform_cloud" {
  source = "../.."

  org     = var.organization
  token   = var.tfe_token
  yamldir = var.yaml_directory

  tagging_policy = {
    customer = var.customer_tag
    # Defaults: enabled = true, enforcement_mode = "advisory",
    # environments = ["dev", "stage", "int", "prod", "pre-prod", "root"],
    # opa_version = "1.7.1".
  }
}

variable "organization" {
  description = "Existing HCP Terraform organization name."
  type        = string
}
variable "tfe_token" {
  description = "Token authorized for the driver's HCP Terraform resources."
  type        = string
  sensitive   = true
}
variable "yaml_directory" {
  description = "Path to the consuming infrastructure YAML directory."
  type        = string
}
variable "customer_tag" {
  description = "Required Customer tag value for this driver instance."
  type        = string
}
