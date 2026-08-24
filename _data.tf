data "aws_s3_bucket" "selected" {
  count = var.module_enabled ? 1 : 0

  bucket = var.s3_bucket_id
}

data "aws_cloudfront_cache_policy" "this" {
  name = var.default_cache_policy
}

data "aws_cloudfront_response_headers_policy" "this" {
  name = var.default_response_headers_policy
}

data "aws_cloudfront_origin_request_policy" "this" {
  name = var.default_origin_request_policy
}

# Resolve every response-headers policy referenced BY NAME from an ordered cache
# behavior. Before 2.5.0 the module held a single policy data source, so only one
# policy could ever be resolved per distribution.
data "aws_cloudfront_response_headers_policy" "by_name" {
  for_each = toset(local.ordered_response_headers_policy_names)

  name = each.value
}

# Cache policy for the framework preset's static-asset behavior.
data "aws_cloudfront_cache_policy" "framework_static" {
  count = local.preset_nextjs ? 1 : 0

  name = local.fw_static_cache_policy
}
