# terraform-cloudflare-url-shortener

A tiny URL shortener that runs entirely on the Cloudflare Workers free plan,
managed with Terraform. Short links are defined declaratively as a Terraform
map and baked into the Worker script — no KV namespace, no database, no
paid features required.

Works nicely as a self-hosted replacement for the discontinued
[Google Short Links](https://support.google.com/a/answer/9140741) (`go/` links).

## How it works

- A Cloudflare Workers script is rendered from a template with your
  `links` map embedded as JSON.
- A proxied placeholder DNS record (`AAAA 100::`) is created for the
  hostname so traffic reaches Cloudflare's edge.
- A Workers route (`<hostname>/*`) sends every request on the hostname to
  the Worker.

Request handling:

| Request | Response |
|---|---|
| `/<known-slug>` | Redirect to the mapped URL with `redirect_status` (default `301`) |
| `/` | `302` to `root_url`, or `404` when `root_url` is `null` |
| anything else | `404` |

Slug lookups use `Object.hasOwn` so prototype property names such as
`constructor` or `__proto__` can never be resolved as links.

## Usage

```hcl
module "url_shortener" {
  source  = "ngs/url-shortener/cloudflare"
  version = "~> 0.1"

  account_id = var.cloudflare_account_id
  zone_id    = var.cloudflare_zone_id
  hostname   = "s.example.com"

  root_url = "https://example.com/"

  links = {
    gh      = "https://github.com/ngs"
    resume  = "https://example.com/resume.pdf"
    "a.txt" = "https://example.com/files/a.txt"
  }
}
```

See [examples/basic](examples/basic) for a complete working example.

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.0 (>= 1.7 to run the included tests) |
| [cloudflare](https://registry.terraform.io/providers/cloudflare/cloudflare/latest) | ~> 5 |

The Cloudflare API token used by the provider needs permission to manage
Workers scripts, Workers routes and DNS records for the target zone.

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|:---:|
| `account_id` | Cloudflare Account ID | `string` | n/a | yes |
| `zone_id` | Cloudflare Zone ID the hostname belongs to | `string` | n/a | yes |
| `hostname` | Fully qualified hostname to serve short links from (e.g. `s.example.com`) | `string` | n/a | yes |
| `links` | Map of slug to destination URL | `map(string)` | `{}` | no |
| `root_url` | URL to redirect to when the root path is requested. Responds with 404 when `null` | `string` | `null` | no |
| `redirect_status` | HTTP status code used for short link redirects (one of `301`, `302`, `307`, `308`) | `number` | `301` | no |
| `script_name` | Name of the Workers script. Defaults to the hostname with dots replaced by dashes | `string` | `null` | no |
| `compatibility_date` | Workers runtime compatibility date | `string` | `"2025-06-01"` | no |

## Outputs

| Name | Description |
|---|---|
| `script_name` | Name of the deployed Workers script |
| `hostname` | Hostname serving the short links |
| `route_pattern` | Workers route pattern |

## Testing

The module ships with two test suites, neither of which needs Cloudflare
credentials:

```sh
# Terraform native tests (mocked provider, plan-only)
terraform init -backend=false
terraform test

# Worker unit tests (no dependencies, Node.js >= 18)
node --test tests/worker.test.mjs
```

## License

[MIT](LICENSE) © Atsushi Nagase
