locals {
  aws_variables = concat(
    [for key, value in {
      AWS_ACCESS_KEY_ID     = var.aws.access_key_id
      AWS_SECRET_ACCESS_KEY = var.aws.secret_access_key
      AWS_SESSION_TOKEN     = var.aws.session_token
      AWS_SECURITY_TOKEN    = var.aws.security_token
      } : {
      key            = key
      value          = var.aws.preserve_credentials ? null : value
      category       = "env"
      sensitive      = true
      preserve_value = var.aws.preserve_credentials
    }],
    [for key, value in {
      AWS_DEFAULT_REGION = var.aws.default_region
      AWS_REGION         = var.aws.region
      } : {
      key            = key
      value          = value
      category       = "env"
      sensitive      = false
      preserve_value = false
    }]
  )
}

module "aws_credentials_variable_set" {
  source = "./modules/variable-set"

  count = var.aws.enabled ? 1 : 0

  name      = var.aws.variable_set_name
  org       = var.org
  variables = local.aws_variables
}

module "tfe_token_variable_set" {
  source = "./modules/variable-set"

  count = var.tfe_token_variable_set.enabled ? 1 : 0

  description = "TFE token for the current organization"
  global      = false
  name        = var.tfe_token_variable_set.name
  org         = var.org
  variables = [
    {
      "category" : "env",
      "key" : "TFE_TOKEN",
      "sensitive" : true,
      "value" : var.token
    }
  ]
}
