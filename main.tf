locals {
  script_name = coalesce(var.script_name, replace(var.hostname, ".", "-"))
}

resource "cloudflare_workers_script" "this" {
  account_id         = var.account_id
  script_name        = local.script_name
  compatibility_date = var.compatibility_date
  main_module        = "worker.js"
  content = templatefile("${path.module}/worker.js.tftpl", {
    links_json      = jsonencode(var.links)
    root_url_json   = jsonencode(var.root_url)
    redirect_status = var.redirect_status
  })
}

resource "cloudflare_dns_record" "this" {
  zone_id = var.zone_id
  name    = var.hostname
  type    = "AAAA"
  content = "100::"
  ttl     = 1
  proxied = true
  comment = "URL shortener worker (Terraform)"
}

resource "cloudflare_workers_route" "this" {
  zone_id = var.zone_id
  pattern = "${var.hostname}/*"
  script  = cloudflare_workers_script.this.script_name

  depends_on = [cloudflare_dns_record.this]
}
