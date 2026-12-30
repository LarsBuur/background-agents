terraform {
  required_version = ">= 1.17.0"

  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
      # Fork: upstream pins below 5.20.0 because that release cannot create Workers on
      # some accounts (cloudflare/terraform-provider-cloudflare#7177). Dreamplan's state
      # was written by 5.22.0, which older providers cannot read. Its lock file pins the version.
      version = ">= 5.16"
    }
    vercel = {
      source  = "vercel/vercel"
      version = "~> 5.33"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

# NOTE: The Vercel provider validates api_token on init even when web_platform = "cloudflare"
# and no Vercel resources are created. The default value is a dummy 24-character lowercase hex
# token that satisfies provider format validation. Do not set vercel_api_token to "" in tfvars
# when using Cloudflare.
provider "vercel" {
  api_token = var.vercel_api_token
  team      = var.web_platform == "vercel" ? var.vercel_team_id : null
}
