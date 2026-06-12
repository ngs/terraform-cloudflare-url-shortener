variable "account_id" {
  description = "Cloudflare Account ID"
  type        = string
}

variable "zone_id" {
  description = "Cloudflare Zone ID the hostname belongs to"
  type        = string
}

variable "hostname" {
  description = "Fully qualified hostname to serve short links from (e.g. `s.example.com`)"
  type        = string
}

variable "links" {
  description = "Map of slug to destination URL"
  type        = map(string)
  default     = {}
}

variable "root_url" {
  description = "URL to redirect to when the root path is requested. Responds with 404 when null"
  type        = string
  default     = null
}

variable "redirect_status" {
  description = "HTTP status code used for short link redirects"
  type        = number
  default     = 301

  validation {
    condition     = contains([301, 302, 307, 308], var.redirect_status)
    error_message = "redirect_status must be one of 301, 302, 307 or 308."
  }
}

variable "script_name" {
  description = "Name of the Workers script. Defaults to the hostname with dots replaced by dashes"
  type        = string
  default     = null
}

variable "compatibility_date" {
  description = "Workers runtime compatibility date"
  type        = string
  default     = "2025-06-01"
}
