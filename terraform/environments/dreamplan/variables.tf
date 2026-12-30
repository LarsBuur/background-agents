# Inputs dreamplan passes to modules/cloudflare-environment. The module validates them.
# Worker settings (sign-in, allowlists, bots, encryption keys) live in deploy.env.

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Workers, KV, R2, and D1 permissions"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID"
  type        = string
}

variable "cloudflare_worker_subdomain" {
  description = "Cloudflare Workers account subdomain (e.g. 'myaccount' — .workers.dev is appended automatically)"
  type        = string
}

variable "vercel_api_token" {
  description = "Vercel API token (required only when web_platform = 'vercel'). Do NOT set to empty string — the Vercel provider validates this on init even when no Vercel resources are created. Leave unset to use the built-in dummy token for Cloudflare-only deployments."
  type        = string
  sensitive   = true
  default     = "000000000000000000000000"
}

variable "vercel_team_id" {
  description = "Vercel team ID (required only when web_platform = 'vercel'). Leave unset when using Cloudflare."
  type        = string
  default     = "unused"
}

variable "modal_token_id" {
  description = "Modal API token ID"
  type        = string
  sensitive   = true
  default     = ""
}

variable "modal_token_secret" {
  description = "Modal API token secret"
  type        = string
  sensitive   = true
  default     = ""
}

variable "modal_workspace" {
  description = "Modal workspace name"
  type        = string
  default     = ""
}

variable "modal_api_secret" {
  description = "Shared secret for authenticating control plane to Modal API calls (generate with: openssl rand -hex 32)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "provider_accounts_encryption_key" {
  description = "Optional existing key for provider account credentials; when blank, Terraform generates and persists a dedicated key. Exposed through the generated_worker_secrets output for the Cloudflare deploy."
  type        = string
  sensitive   = true
  nullable    = false
  default     = ""
}

variable "enable_github_bot" {
  description = "Provision the GitHub bot Worker script, KV namespace and autofix queues. Must match ENABLE_GITHUB_BOT for the Cloudflare deploy."
  type        = bool
  default     = false
}

variable "enable_slack_bot" {
  description = "Provision the Slack bot Worker script, KV namespace and completion queues. Must match ENABLE_SLACK_BOT for the Cloudflare deploy."
  type        = bool
  default     = true
}

variable "enable_linear_bot" {
  description = "Provision the Linear bot Worker script and KV namespace. Must match ENABLE_LINEAR_BOT for the Cloudflare deploy."
  type        = bool
  default     = false
}

variable "web_platform" {
  description = "Platform for the web app deployment: 'vercel' or 'cloudflare' (OpenNext)"
  type        = string
  default     = "vercel"
}

variable "web_serverless_region" {
  description = "Vercel function region for the web project only; requires a web redeploy after apply. Unused when web_platform is cloudflare."
  type        = string
  default     = "arn1" # The live project runs in Stockholm.
}

variable "deployment_name" {
  description = "Unique deployment name used in URLs and resource names. Use something unique like your GitHub username or company name (e.g., 'acme', 'johndoe'). This will create URLs like: open-inspect-{deployment_name}.vercel.app"
  type        = string
}

variable "app_name" {
  description = "Display name shown in the web UI tab title, sign-in page, bot messages (Slack, Linear), PR body footer, and outbound HTTP User-Agent headers."
  type        = string
  default     = "Open-Inspect"
}

variable "app_icon_url" {
  description = "Optional URL (absolute or root-relative) to a custom logo image for the command menu and browser favicon. Leave empty to use the built-in favicon and default in-app icon."
  type        = string
  default     = ""
}

variable "project_root" {
  description = "Root path to the project repository"
  type        = string
  default     = "../../../"
}

variable "web_app_custom_domain" {
  description = "Hostname of the Vercel web app. Must match VERCEL_CUSTOM_DOMAIN for the Worker deploy."
  type        = string
}
