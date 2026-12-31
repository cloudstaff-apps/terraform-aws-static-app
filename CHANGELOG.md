# Changelog

## 2.5.0 (unreleased) — `feature/cs-2.5.0`

Cloudstaff line, branched from `2.4.0-6` (`21c0bc0`, tip of `nitin-function_association`).

**Every change is additive. With no new variable set, the rendered distribution is
identical to `2.4.0-6`.** Bumping the `?ref=` alone must produce `No changes.`

### Added

- `default_cache_behavior_function_association` — attach CloudFront Functions to the
  **default** cache behavior. This is what removes the need for a catch-all `/*`
  ordered behavior shadowing the default one just to host a URI rewrite.
- `response_headers_policy_id` / `response_headers_policy_name` on ordered cache
  behaviors, with a `for_each` data-source map. Before this, the module held a single
  response-headers policy data source, so only one policy was resolvable per
  distribution and ordered behaviors could carry none at all.
- `ordered_cache_behavior_inherit_response_headers_policy` (default `false`) — opt in
  to inheriting the default behavior's policy on behaviors that name none.
- `custom_error_responses` — a list. `null` keeps the hardcoded `404 -> 200 /index.html`.
- `framework` + `framework_options` presets: `nextjs` and `spa`. The preset attaches
  a rewrite function ARN, adds the static-asset behavior, and sets a real 404.
- `cloudfront_function_event_type` for the attached function.
- `trusted_key_groups` + `key_groups.tf` (from upstream) for signed URLs and cookies.
- `use_origin_access_control` — OAC instead of the legacy OAI. Off by default.
- `tags` on the distribution.
- `enabled` (default `true`): `false` switches the site off and keeps the distribution.
- `default_cache_behavior_cached_methods`, `default_cache_behavior_compress`.
- Outputs: `cloudfront_distribution_id`, `cloudfront_distribution_arn`,
  `cloudfront_origin_access_control_id`, `cloudfront_key_group_ids`.

### Out of scope, by decision

**The module does not create CloudFront Functions.** It attaches an ARN and nothing
more. Create and publish the function where you manage edge code -- the wrapper repo
alongside the `aws_cloudfront_function` resource, or a dedicated edge repo. Keeping
creation out means the module never owns the rewrite's lifecycle, and an app with its
own edge logic uses the same attachment path as one using the preset.

### Changed

- `lambda_edge` now accepts `event_type`, falling back to the historical
  `origin_request` key which — despite the name — always held the event type.
- `required_version` is `>= 1.0.0`. The old `>= 0.12.0` was never true.

### Notes on the two live console-created functions

Both are unmanaged today and referenced only by ARN.

- **`nextjs-route`** backs all eleven appdemo apps, and a same-named function also
  exists in `cloudstaff-prod` (032112597807). One shared, hand-editable function is a
  single point of failure for every Next.js app in an account; this module creates
  one `<name>-router` per distribution instead. Its logic is
  `if (!uri.includes(".") && !uri.endsWith("/")) uri += ".html"`, which differs from
  `functions/nextjs-router.js` in three cases, all of them fixes rather than
  regressions:

  | URI | `nextjs-route` | this module |
  |---|---|---|
  | `/console/users/` | `/console/users/` (404) | `/console/users.html` |
  | `/v1.2/report` | `/v1.2/report` (404) | `/v1.2/report.html` |
  | `/` | unchanged, relies on `default_root_object` | `/index.html` |

  The dot check is the substantive one: `includes(".")` tests the whole path, so any
  URL with a dot in a non-final segment silently skips the rewrite.

- **`og-meta-handler`** on `jobs` is app-specific, not a router: it 302s social-media
  crawlers on `/job-preview/{id}` to an OG-meta API endpoint. It must not be replaced
  by the preset. Set `cloudfront_function_code` (the module publishes it and attaches
  it) or `framework_options.router_function_arn` (attach the existing one). Note the
  console shows a `FILE_EXTENSION_PATTERN` that is unused in the visible portion and a
  comment numbered "1.", so there is more code below the fold than was captured.

Before porting either, export the **LIVE** stage, not what the console Build tab
shows — that is the Development version:

    aws cloudfront describe-function --name nextjs-route --stage LIVE

### Deliberately not taken from upstream

- **`coalesce(var.dynamic_ordered_cache_behavior, [])`.** Upstream's null-guard fails
  on real Cloudstaff config: these inputs are `type = any` holding heterogeneous
  objects, and Terraform cannot unify an empty tuple with them
  ("Inconsistent conditional result types"). It would break all twelve production
  apps that use ordered behaviors. `concat()` preserves per-element types and is used
  instead. Callers must pass a list, never `null` — as was already true in `2.4.0-6`.
- **`optional()` with defaults.** sam-platform runs Terraform 1.2.6; `optional()` needs
  1.3+. Upstream uses it 20 times, so upstream's variables could never have been merged.
- **Upstream's `forwarded_values` default cache behavior.** This fork already uses the
  modern `cache_policy_id` / `origin_request_policy_id` / `response_headers_policy_id`
  model, which is mutually exclusive with `forwarded_values`. Taking upstream here
  would be a regression.
