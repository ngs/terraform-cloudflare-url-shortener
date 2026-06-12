output "script_name" {
  description = "Name of the deployed Workers script"
  value       = cloudflare_workers_script.this.script_name
}

output "hostname" {
  description = "Hostname serving the short links"
  value       = var.hostname
}

output "route_pattern" {
  description = "Workers route pattern"
  value       = cloudflare_workers_route.this.pattern
}
