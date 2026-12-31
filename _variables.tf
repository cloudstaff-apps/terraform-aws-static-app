variable "name" {}

variable "s3_bucket_id" {}

variable "hostnames" {
  type = list(string)
}

variable "hosted_zone" {}

variable "certificate_arn" {}

variable "hostname_create" {
  description = "Create hostname in the hosted zone passed?"
  default     = true
}

variable "hostname_alias" {
  description = "Create an Alias host in route53 for Cloudfront (instead of CNAME)?"
  default     = false
}

variable "is_ipv6_enabled" {
  description = "enable ipv6 support"
  default     = true
}

variable "cloudfront_forward_headers" {
  default     = ["*"]
  description = "Headers to forward to origin from CloudFront"
}

variable "cloudfront_logging_bucket" {
  type        = string
  default     = ""
  description = "Bucket to store logs from app"
}

variable "cloudfront_logging_prefix" {
  type        = string
  default     = ""
  description = "Logging prefix"
}

variable "cloudfront_origin_keepalive_timeout" {
  default     = 5
  description = "The amount of time, in seconds, that CloudFront maintains an idle connection with a custom origin server before closing the connection. Valid values are from 1 to 60 seconds."
}

variable "cloudfront_origin_read_timeout" {
  default     = 30
  description = "The amount of time, in seconds, that CloudFront waits for a response from a custom origin. The value applies both to the time that CloudFront waits for an initial response and the time that CloudFront waits for each subsequent packet. Valid values are from 4 to 60 seconds."
}

variable "minimum_protocol_version" {
  description = <<EOF
    The minimum version of the SSL protocol that you want CloudFront to use for HTTPS connections. 
    Can only be set if cloudfront_default_certificate = false. One of SSLv3, TLSv1, TLSv1_2016, 
    TLSv1.1_2016, TLSv1.2_2018 or TLSv1.2_2019. Default: TLSv1. NOTE: If you are using a custom 
    certificate (specified with acm_certificate_arn or iam_certificate_id), and have specified 
    sni-only in ssl_support_method, TLSv1 or later must be specified. If you have specified vip 
    in ssl_support_method, only SSLv3 or TLSv1 can be specified. If you have specified 
    cloudfront_default_certificate, TLSv1 must be specified.
    EOF

  type    = string
  default = "TLSv1.2_2019"
}

variable "restriction_type" {
  description = "The restriction type of your CloudFront distribution geolocation restriction. Options include none, whitelist, blacklist"
  type        = string
  default     = "none"
}

variable "restriction_location" {
  description = "The ISO 3166-1-alpha-2 codes for which you want CloudFront either to distribute your content (whitelist) or not distribute your content (blacklist)"
  type        = list(any)
  default     = []
}

variable "cloudfront_web_acl_id" {
  default     = ""
  description = "Optional web acl (WAF) to attach to CloudFront"
}

variable "default_root_object" {
  type        = string
  default     = "index.html"
  description = "Set the default file for the application"
}

variable "dynamic_custom_origin_config" {
  description = "Configuration for the custom origin config to be used in dynamic block"
  type        = any
  default     = []
}

variable "dynamic_ordered_cache_behavior" {
  description = "Ordered Cache Behaviors to be used in dynamic block"
  type        = any
  default     = []
}

variable "enabled" {
  description = "Whether the distribution serves requests. false switches the site off and keeps the distribution and its settings."
  type        = bool
  default     = true
}

variable "module_enabled" {
  description = "Enable the module to create resources"
  default     = true
}

variable "default_cache_behavior_forward_query_string" {
  default     = true
  description = "Default cache behavior forward"
}

variable "default_cache_behavior_forward_headers" {
  default     = ["Access-Control-Request-Headers", "Access-Control-Request-Method", "Origin"]
  description = "Default cache behavior headers forward"
}

variable "default_cache_behavior_cookies_forward" {
  default     = "all"
  description = "Default cache behavior cookies forward"
}

variable "default_cache_behavior_allowed_methods" {
  default     = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
  description = "Methods allowed for default origin cache behavior"
}

variable "default_response_headers_policy" {
  default     = "Managed-CORS-with-preflight-and-SecurityHeadersPolicy"
  description = "The name of a response headers policy"
}

variable "default_cache_policy" {
  default     = "Managed-CachingOptimized"
  description = "The name of a cache policy"
}

variable "default_origin_request_policy" {
  default     = "Managed-CORS-S3Origin"
  description = "The name of a Origin request policy"
}

variable "default_price_class" {
  default     = "PriceClass_All"
  description = "The name of default PriceClass"
}

variable "default_viewer_protocol_policy" {
  default     = "redirect-to-https"
  description = "The name of default protocal policy"
}

variable "wait_for_deployment" {
  default     = false
  description = "If enabled, the resource will wait for the distribution status to change from InProgress to Deployed"
}

variable "response_page_path" {
  default     = "/index.html"
  description = "Custom error response page path"
}

variable "lambda_edge" {
  default     = []
  description = "Lambda EDGE configuration"
}

variable "default_threshold" {
  description = "The default threshold for the metric."
  default     = 5
}

variable "default_evaluation_periods" {
  description = "The default amount of evaluation periods."
  default     = 2
}

variable "default_period" {
  description = "The default evaluation period."
  default     = 60
}

variable "default_comparison_operator" {
  description = "The default comparison operator."
  default     = "GreaterThanOrEqualToThreshold"
}

variable "default_statistic" {
  description = "The default statistic."
  default     = "Average"
}
variable "alarms" {
  type        = map(any)
  default     = {}
  description = <<EOF
The keys of the map are the metric names. This list must be given as a comma-separated string.
The following arguments are supported:
  - comparison_operator: GreaterThanOrEqualToThreshold, GreaterThanThreshold, LessThanThreshold, LessThanOrEqualToThreshold
  - evaluation_periods: The number of periods over which data is compared to the specified threshold.
  - period: The period in seconds over which the specified statistic is applied.
  - statistic: The statistic to apply to the alarm's associated metric.
  - threshold: The number of occurances over a given period.
  - actions: The actions to execute when the alarm transitions into an ALARM state (ARN). 
  - ok_actions: The list of actions to execute when this alarm transitions into an OK state from any other state (ARN). 
EOF
}
# ---------------------------------------------------------------------------
# 2.5.0 additions.
#
# Every variable below defaults to a value that renders the distribution
# EXACTLY as 2.4.0-6 did. Upgrading the ref is a no-op until one is set.
# No optional() with defaults anywhere: sam-platform runs Terraform 1.2.6.
# ---------------------------------------------------------------------------

variable "tags" {
  description = "Tags applied to the CloudFront distribution. Enables per-app cost allocation and gives deploy tooling a stable lookup key instead of string-matching the comment field."
  type        = map(string)
  default     = {}
}

variable "default_cache_behavior_cached_methods" {
  description = "Methods CloudFront caches on the default cache behavior."
  type        = list(string)
  default     = ["GET", "HEAD"]
}

variable "default_cache_behavior_compress" {
  description = "Automatically compress objects on the default cache behavior."
  type        = bool
  default     = true
}

variable "default_cache_behavior_function_association" {
  description = <<-EOF
    CloudFront Functions to attach to the DEFAULT cache behavior.

    This is the only place a URI rewrite can run for every request, which is what
    removes the need for a catch-all "/*" ordered cache behavior shadowing the
    default one.

    List of objects: [{ event_type = "viewer-request", function_arn = "arn:..." }]
    CloudFront allows at most one function per event type per behavior.

    When non-empty this overrides whatever the `framework` preset would attach.
  EOF
  type        = any
  default     = []
}

variable "ordered_cache_behavior_inherit_response_headers_policy" {
  description = <<-EOF
    When true, an ordered cache behavior that names neither
    `response_headers_policy_id` nor `response_headers_policy_name` inherits the
    policy resolved from `default_response_headers_policy`.

    Defaults to false, reproducing 2.4.0-6 where ordered behaviors carried no
    response-headers policy at all. Turn it on per app and read the plan first:
    an app whose behaviors shadow the default one is currently serving no
    security headers, and enabling inheritance is what fixes that.
  EOF
  type        = bool
  default     = false
}

variable "custom_error_responses" {
  description = <<-EOF
    Custom error responses for the distribution.

    Null keeps the single hardcoded block 2.4.0-6 emitted:
      404 -> 200, body `response_page_path` (default "/index.html").

    Example, for a framework that ships a real 404 document:
      [{ error_code = 404, response_code = 404, response_page_path = "/404.html" },
       { error_code = 403, response_code = 404, response_page_path = "/404.html" }]
  EOF
  type        = any
  default     = null
}

variable "trusted_key_groups" {
  description = "Public keys to create and attach as a trusted key group on the default cache behavior, for signed URLs and signed cookies."
  type = list(object({
    name                = string
    public_key_contents = string
  }))
  default = []
}



variable "cloudfront_function_event_type" {
  description = "Event type used when the module attaches a function ARN it was given: viewer-request or viewer-response."
  type        = string
  default     = "viewer-request"

  validation {
    condition     = contains(["viewer-request", "viewer-response"], var.cloudfront_function_event_type)
    error_message = "cloudfront_function_event_type must be viewer-request or viewer-response."
  }
}

variable "use_origin_access_control" {
  description = <<-EOF
    Use Origin Access Control instead of the legacy Origin Access Identity for the
    S3 origin. OAC is what AWS recommends and is required for SSE-KMS buckets.

    Flipping this on an existing distribution rewrites both the origin and the
    bucket policy. Plan it deliberately, one app at a time.
  EOF
  type        = bool
  default     = false
}

variable "framework" {
  description = <<-EOF
    Preset that expands into the CloudFront configuration a framework needs, so an
    app never hand-writes cache behaviors.

      ""        no preset. Behaves exactly as 2.4.0-6.
      "nextjs"  static export: URI rewrite on the DEFAULT behavior, one long-cache
                behavior for the static asset prefix, and a real 404.
      "spa"     single-page app: 404 -> 200 /index.html, stated explicitly instead
                of inherited from the old hardcoded block.
  EOF
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "nextjs", "spa"], var.framework)
    error_message = "framework must be one of: \"\", \"nextjs\", \"spa\"."
  }
}

variable "framework_options" {
  description = <<-EOF
    Tuning for `framework`. All keys optional.

      trailing_slash            bool    false             MUST match next.config
      static_asset_path_pattern string  "/_next/static/*"
      static_cache_policy       string  "Managed-CachingOptimized"
      not_found_page            string  "/404.html"
      not_found_status          number  404
      router_function_arn       string  null   ARN of the URI-rewrite function

    This module does NOT create CloudFront Functions. Create and publish the
    function wherever you manage it and pass its ARN here, or use the more
    explicit `default_cache_behavior_function_association`.

    trailing_slash and static_asset_path_pattern must match the framework build.
    next.config `trailingSlash: false` (the default) exports /about.html; `true`
    exports /about/index.html. The rewrite function has to agree with whichever
    you use -- getting it wrong is a site-wide 404, not a subtle bug.
  EOF
  type        = any
  default     = {}
}
