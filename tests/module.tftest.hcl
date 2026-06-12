mock_provider "cloudflare" {}

variables {
  account_id = "0123456789abcdef0123456789abcdef"
  zone_id    = "fedcba9876543210fedcba9876543210"
  hostname   = "s.example.com"
  root_url   = "https://example.com/"

  links = {
    gh           = "https://github.com/ngs"
    "id_rsa.pub" = "https://example.com/id_rsa.pub"
  }
}

run "script_content_embeds_links" {
  command = plan

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "\"gh\":\"https://github.com/ngs\"")
    error_message = "Worker script content must embed the gh slug and its destination URL."
  }

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "\"id_rsa.pub\":\"https://example.com/id_rsa.pub\"")
    error_message = "Worker script content must embed dotted slugs verbatim."
  }

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "\"https://example.com/\"")
    error_message = "Worker script content must embed root_url as JSON."
  }

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "REDIRECT_STATUS = 301")
    error_message = "Worker script content must embed the default redirect status 301."
  }
}

run "route_pattern_covers_hostname" {
  command = plan

  assert {
    condition     = cloudflare_workers_route.this.pattern == "s.example.com/*"
    error_message = "Workers route pattern must be \"<hostname>/*\"."
  }
}

run "default_script_name_from_hostname" {
  command = plan

  assert {
    condition     = cloudflare_workers_script.this.script_name == "s-example-com"
    error_message = "Default script_name must be the hostname with dots replaced by dashes."
  }

  assert {
    condition     = cloudflare_workers_route.this.script == "s-example-com"
    error_message = "Workers route must reference the script by its name."
  }
}

run "explicit_script_name_is_used" {
  command = plan

  variables {
    script_name = "my-shortener"
  }

  assert {
    condition     = cloudflare_workers_script.this.script_name == "my-shortener"
    error_message = "An explicitly provided script_name must be used as-is."
  }
}

run "dns_record_is_proxied_placeholder" {
  command = plan

  assert {
    condition     = cloudflare_dns_record.this.type == "AAAA"
    error_message = "DNS record must be an AAAA record."
  }

  assert {
    condition     = cloudflare_dns_record.this.content == "100::"
    error_message = "DNS record must point at the 100:: placeholder address."
  }

  assert {
    condition     = cloudflare_dns_record.this.proxied == true
    error_message = "DNS record must be proxied so the Workers route receives traffic."
  }

  assert {
    condition     = cloudflare_dns_record.this.name == "s.example.com"
    error_message = "DNS record name must be the configured hostname."
  }
}

run "rejects_invalid_redirect_status" {
  command = plan

  variables {
    redirect_status = 400
  }

  expect_failures = [
    var.redirect_status,
  ]
}

run "accepts_alternative_redirect_status" {
  command = plan

  variables {
    redirect_status = 308
  }

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "REDIRECT_STATUS = 308")
    error_message = "Worker script content must embed a customized redirect status."
  }
}

run "null_root_url_renders_as_json_null" {
  command = plan

  variables {
    root_url = null
  }

  assert {
    condition     = strcontains(cloudflare_workers_script.this.content, "ROOT_URL = null")
    error_message = "A null root_url must render as JSON null in the Worker script."
  }
}
