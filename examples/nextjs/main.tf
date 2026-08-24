# A Next.js static-export app. Compare with the ~90 lines of hand-written
# ordered_cache_behavior this replaces.
#
# The module does NOT create the CloudFront Function. Create and publish it where
# you manage edge code, then pass the ARN in. Everything else the framework needs
# -- the asset behavior, the real 404, the response-headers policy -- comes from
# the preset.
#
# In the platform repo's config-<workspace>.yml an app entry becomes:
#
#   - name: policy-builder
#     hostnames: [policy-builder.stage.cloudstaff.app]
#     hosted_zone: stage.cloudstaff.app
#     framework: nextjs
#     framework_options:
#       router_function_arn: "arn:aws:cloudfront::642726353041:function/nextjs-route"

resource "aws_cloudfront_function" "nextjs_router" {
  name    = "nextjs-route"
  runtime = "cloudfront-js-2.0"
  publish = true
  code    = file("${path.module}/nextjs-router.js")
}

module "static_app" {
  source = "git::https://github.com/cloudstaff-apps/terraform-aws-static-app.git?ref=2.5.0"

  name            = "nonprod-demo-policy-builder"
  s3_bucket_id    = aws_s3_bucket.this.id
  hostnames       = ["policy-builder.stage.cloudstaff.app"]
  hosted_zone     = "stage.cloudstaff.app"
  certificate_arn = var.certificate_arn

  framework = "nextjs"

  framework_options = {
    router_function_arn = aws_cloudfront_function.nextjs_router.arn

    # Defaults shown. These must agree with the framework build and with the
    # rewrite function -- next.config trailingSlash decides whether the export is
    # /about.html or /about/index.html, and the function has to match.
    static_asset_path_pattern = "/_next/static/*"
    static_cache_policy       = "Managed-CachingOptimized"
    not_found_page            = "/404.html"
    not_found_status          = 404
  }
}

# The preset expands to:
#   - the supplied function attached at viewer-request on the DEFAULT cache
#     behavior, which is what removes the need for a catch-all "/*" behavior
#   - one ordered behavior for /_next/static/* on Managed-CachingOptimized,
#     carrying the same response-headers policy as the default behavior
#   - custom_error_response 404 -> 404 /404.html, instead of 404 -> 200 /index.html
#
# For an app with its own edge logic (jobs/og-meta-handler), skip the preset's
# router_function_arn and attach explicitly instead:
#
#   default_cache_behavior_function_association = [{
#     event_type   = "viewer-request"
#     function_arn = aws_cloudfront_function.og_meta_handler.arn
#   }]

resource "aws_s3_bucket" "this" {
  bucket = "static-apps-nonprod-demo-policy-builder"
}

variable "certificate_arn" {
  type = string
}
