# Dreamplan Cloudflare environment (agents.dreamplan.io).
#
# Every resource lives in upstream's modules/cloudflare-environment module. This
# root fixes the state location (backend.tf), configures providers (versions.tf)
# and passes only the inputs dreamplan uses. Fork-only resources belong here, not
# in the shared modules, so upstream syncs apply to the modules cleanly.
#
# Worker code, bindings, secrets and D1 migrations are deployed separately by
# scripts/cloudflare-deploy/deploy.mjs. See LARS_README.md for the order.

module "environment" {
  source = "../../modules/cloudflare-environment"

  cloudflare_api_token             = var.cloudflare_api_token
  cloudflare_account_id            = var.cloudflare_account_id
  cloudflare_worker_subdomain      = var.cloudflare_worker_subdomain
  vercel_api_token                 = var.vercel_api_token
  vercel_team_id                   = var.vercel_team_id
  modal_token_id                   = var.modal_token_id
  modal_token_secret               = var.modal_token_secret
  modal_workspace                  = var.modal_workspace
  modal_api_secret                 = var.modal_api_secret
  provider_accounts_encryption_key = var.provider_accounts_encryption_key
  enable_github_bot                = var.enable_github_bot
  enable_slack_bot                 = var.enable_slack_bot
  enable_linear_bot                = var.enable_linear_bot
  sandbox_provider                 = "modal"
  web_platform                     = var.web_platform
  web_serverless_region            = var.web_serverless_region
  deployment_name                  = var.deployment_name
  app_name                         = var.app_name
  app_icon_url                     = var.app_icon_url
  project_root                     = var.project_root
}

# The shared module has no Vercel custom domain, so this root owns it. The
# Worker deploy needs the same hostname as VERCEL_CUSTOM_DOMAIN.
resource "vercel_project_domain" "web_app" {
  project_id = module.environment.web_app_project_id
  team_id    = var.vercel_team_id
  domain     = var.web_app_custom_domain
}
