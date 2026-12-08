
locals {
  scm_providers = {
    github = {
      provider = "github"
      http_url = "https://github.com"
      api_url  = "https://api.github.com"
    }
    gitlab = {
      provider = "gitlab_hosted"
      http_url = "https://gitlab.com"
      api_url  = "https://gitlab.com/api/v4"
    }
    bitbucket = {
      provider = "bitbucket_hosted"
      http_url = "https://bitbucket.org"
      api_url  = "https://api.bitbucket.org/2.0"
    }
  }

  # check to see if token is actually SCM token or TFC token ID
  create_oauth_client = var.git_enabled && substr(var.git_token, 0, 3) != "ot-"

  # if token is TFC token ID then resource should not be created and provided token should be used
  oauth_token_id = local.create_oauth_client ? tfe_oauth_client.this[0].oauth_token_id : var.git_token

  yaml_files = module.infra_yaml_loader.yaml_files

  # targetdir is the local copy of rootdir in the connected repository.
  vcs_target_segments = compact([for segment in split("/", var.rootdir) : segment if segment != "."])
  vcs_checkout_root   = "${trimsuffix(abspath(join("/", concat([var.targetdir], [for segment in local.vcs_target_segments : ".."]))), "/")}/"
  yaml_directory      = "${trimsuffix(abspath(var.yamldir), "/")}/"
  vcs_yaml_directory  = trimprefix(local.yaml_directory, local.vcs_checkout_root)
  yaml_in_checkout    = startswith(local.yaml_directory, local.vcs_checkout_root)
}
