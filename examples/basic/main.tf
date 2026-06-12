terraform {
  required_version = ">= 1.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5"
    }
  }
}

provider "cloudflare" {
  # Set CLOUDFLARE_API_TOKEN in your environment, or configure
  # api_token here.
}

variable "account_id" {
  description = "Cloudflare Account ID"
  type        = string
}

variable "zone_id" {
  description = "Cloudflare Zone ID for the hostname's zone"
  type        = string
}

module "url_shortener" {
  source  = "ngs/url-shortener/cloudflare"
  version = "~> 0.1"

  account_id = var.account_id
  zone_id    = var.zone_id
  hostname   = "s.example.com"

  root_url = "https://example.com/"

  links = {
    gh     = "https://github.com/ngs"
    resume = "https://example.com/resume.pdf"
  }
}

output "route_pattern" {
  value = module.url_shortener.route_pattern
}
