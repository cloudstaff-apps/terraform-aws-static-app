locals {
  # ---- framework preset ----------------------------------------------------
  # This module does NOT create CloudFront Functions. The URI-rewrite function is
  # created and published wherever you manage it; the module only attaches an ARN.
  preset_nextjs = var.framework == "nextjs"
  preset_spa    = var.framework == "spa"

  fw_static_path_pattern = try(var.framework_options.static_asset_path_pattern, "/_next/static/*")
  fw_static_cache_policy = try(var.framework_options.static_cache_policy, "Managed-CachingOptimized")
  fw_not_found_page      = try(var.framework_options.not_found_page, "/404.html")
  fw_not_found_status    = try(var.framework_options.not_found_status, 404)
  fw_router_arn          = try(var.framework_options.router_function_arn, null)

  # try(): indexing a count = 0 resource is an error, not null.
  fw_static_cache_policy_id = try(data.aws_cloudfront_cache_policy.framework_static[0].id, null)

  # ---- inputs --------------------------------------------------------------
  # Deliberately NOT null-guarded with a conditional or coalesce().
  #
  # Both of these are type = any and hold heterogeneous objects: one behavior
  # carries min_ttl/cache_policy_id, the next carries response_headers_policy_name
  # instead. Terraform cannot unify an empty tuple with such a tuple, so both
  #     var.x == null ? [] : var.x
  #     coalesce(var.x, [])
  # fail with "Inconsistent conditional result types" on real Cloudstaff config.
  # (Upstream's coalesce() guard would break all 12 apps using ordered behaviors.)
  #
  # concat() preserves per-element types and is safe, so the preset composes with
  # concat and the variables are otherwise passed straight through, exactly as
  # 2.4.0-6 did. Callers must pass a list, never null -- both defaults are [].
  ordered_response_headers_policy_names = distinct(compact([
    for cb in var.dynamic_ordered_cache_behavior : try(cb.response_headers_policy_name, "")
  ]))

  # ---- default cache behavior ---------------------------------------------
  # An explicit default_cache_behavior_function_association always wins; otherwise
  # the preset attaches the ARN it was given, if it was given one.
  preset_default_function_association = local.fw_router_arn != null ? [{
    event_type   = var.cloudfront_function_event_type
    function_arn = local.fw_router_arn
  }] : []

  default_function_association = length(var.default_cache_behavior_function_association) > 0 ? var.default_cache_behavior_function_association : local.preset_default_function_association

  # ---- ordered cache behaviors --------------------------------------------
  # Prepended: CloudFront evaluates ordered behaviors in order and the asset
  # prefix must match before anything broader an app adds itself.
  preset_ordered_cache_behavior = local.preset_nextjs ? [{
    path_pattern               = local.fw_static_path_pattern
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    target_origin_id           = "s3Origin"
    compress                   = true
    cache_policy_id            = local.fw_static_cache_policy_id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.this.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.this.id
    viewer_protocol_policy     = var.default_viewer_protocol_policy
  }] : []

  ordered_cache_behavior = concat(local.preset_ordered_cache_behavior, var.dynamic_ordered_cache_behavior)

  # ---- custom error responses ---------------------------------------------
  legacy_error_responses = [{
    error_code         = 404
    response_code      = 200
    response_page_path = var.response_page_path
  }]

  preset_error_responses = local.preset_nextjs ? [{
    error_code         = 404
    response_code      = local.fw_not_found_status
    response_page_path = local.fw_not_found_page
  }] : local.legacy_error_responses

  error_responses = var.custom_error_responses != null ? var.custom_error_responses : (
    var.framework != "" ? local.preset_error_responses : local.legacy_error_responses
  )

  # ---- origin access -------------------------------------------------------
  use_oai = !var.use_origin_access_control
}
