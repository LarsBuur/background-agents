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
  }
}
