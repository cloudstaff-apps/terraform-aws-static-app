resource "aws_cloudfront_origin_access_identity" "default" {
  count   = var.module_enabled && local.use_oai ? 1 : 0
  comment = "${var.name}-s3"
}

resource "aws_cloudfront_origin_access_control" "default" {
  count                             = var.module_enabled && var.use_origin_access_control ? 1 : 0
  name                              = "${var.name}-s3"
  description                       = "Managed by Terraform for ${var.name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "default" {
  count = var.module_enabled ? 1 : 0

  enabled             = var.enabled
  is_ipv6_enabled     = var.is_ipv6_enabled
  comment             = var.name
  aliases             = var.hostnames
  price_class         = var.default_price_class
  default_root_object = var.default_root_object
  wait_for_deployment = var.wait_for_deployment
  tags                = length(var.tags) > 0 ? var.tags : null

  origin {
    domain_name              = data.aws_s3_bucket.selected[0].bucket_regional_domain_name
    origin_id                = "s3Origin"
    origin_access_control_id = var.use_origin_access_control ? aws_cloudfront_origin_access_control.default[0].id : null

    dynamic "s3_origin_config" {
      for_each = local.use_oai ? [1] : []
      content {
        origin_access_identity = aws_cloudfront_origin_access_identity.default[0].cloudfront_access_identity_path
      }
    }
  }

  dynamic "origin" {
    for_each = [for i in var.dynamic_custom_origin_config : {
      domain_name              = i.domain_name
      origin_id                = i.origin_id != "" ? i.origin_id : "default"
      path                     = lookup(i, "origin_path", null)
      http_port                = i.http_port != "" ? i.http_port : 80
      https_port               = i.https_port != "" ? i.https_port : 443
      origin_protocol_policy   = i.origin_protocol_policy != "" ? i.origin_protocol_policy : "https-only"
      origin_read_timeout      = i.origin_read_timeout
      origin_keepalive_timeout = i.origin_keepalive_timeout
      origin_ssl_protocols     = lookup(i, "origin_ssl_protocols", ["SSLv3", "TLSv1.1", "TLSv1.2", "TLSv1"])
      custom_header            = lookup(i, "custom_header", null)
    }]

    content {
      domain_name = origin.value.domain_name
      origin_id   = origin.value.origin_id
      origin_path = origin.value.path

      dynamic "custom_header" {
        for_each = origin.value.custom_header == null ? [] : [for i in origin.value.custom_header : {
          name  = i.name
          value = i.value
        }]
        content {
          name  = custom_header.value.name
          value = custom_header.value.value
        }
      }

      custom_origin_config {
        http_port                = origin.value.http_port
        https_port               = origin.value.https_port
        origin_keepalive_timeout = origin.value.origin_keepalive_timeout
        origin_read_timeout      = origin.value.origin_read_timeout
        origin_protocol_policy   = origin.value.origin_protocol_policy
        origin_ssl_protocols     = origin.value.origin_ssl_protocols
      }
    }
  }

  dynamic "logging_config" {
    for_each = compact([var.cloudfront_logging_bucket])

    content {
      include_cookies = false
      bucket          = var.cloudfront_logging_bucket
      prefix          = var.cloudfront_logging_prefix
    }
  }

  default_cache_behavior {
    allowed_methods            = var.default_cache_behavior_allowed_methods
    cached_methods             = var.default_cache_behavior_cached_methods
    target_origin_id           = "s3Origin"
    compress                   = var.default_cache_behavior_compress
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.this.id
    cache_policy_id            = data.aws_cloudfront_cache_policy.this.id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.this.id
    trusted_key_groups         = length(var.trusted_key_groups) > 0 ? [for kg in aws_cloudfront_key_group.default : kg.id] : null

    dynamic "lambda_function_association" {
      for_each = [for i in var.lambda_edge : {
        # Historical wart: the input key is called `origin_request` but it holds
        # the event type. `event_type` is now accepted and preferred.
        event_type   = lookup(i, "event_type", lookup(i, "origin_request", null))
        include_body = lookup(i, "include_body", null)
        lambda_arn   = i.lambda_arn
      }]
      content {
        event_type   = lambda_function_association.value.event_type
        include_body = lambda_function_association.value.include_body
        lambda_arn   = lambda_function_association.value.lambda_arn
      }
    }

    # The change that removes the need for a catch-all "/*" ordered behavior.
    dynamic "function_association" {
      iterator = fn
      for_each = local.default_function_association
      content {
        event_type   = fn.value.event_type
        function_arn = fn.value.function_arn
      }
    }

    viewer_protocol_policy = var.default_viewer_protocol_policy
  }

  dynamic "ordered_cache_behavior" {
    for_each = local.ordered_cache_behavior
    iterator = cache_behavior

    content {
      path_pattern     = cache_behavior.value.path_pattern
      allowed_methods  = cache_behavior.value.allowed_methods
      cached_methods   = cache_behavior.value.cached_methods
      target_origin_id = cache_behavior.value.target_origin_id
      compress         = lookup(cache_behavior.value, "compress", null)
      cache_policy_id  = lookup(cache_behavior.value, "cache_policy_id", null)

      origin_request_policy_id = lookup(
        cache_behavior.value,
        "origin_request_policy_id",
        data.aws_cloudfront_origin_request_policy.this.id
      )

      # id wins over name; name is resolved from the by_name data source map.
      # Falls back to the default behavior's policy only when inheritance is on.
      response_headers_policy_id = try(
        cache_behavior.value.response_headers_policy_id,
        data.aws_cloudfront_response_headers_policy.by_name[cache_behavior.value.response_headers_policy_name].id,
        var.ordered_cache_behavior_inherit_response_headers_policy ? data.aws_cloudfront_response_headers_policy.this.id : null,
      )

      dynamic "lambda_function_association" {
        iterator = lambda
        for_each = lookup(cache_behavior.value, "lambda_function_association", [])
        content {
          event_type   = lambda.value.event_type
          lambda_arn   = lambda.value.lambda_arn
          include_body = lookup(lambda.value, "include_body", null)
        }
      }

      dynamic "function_association" {
        iterator = fn
        for_each = lookup(cache_behavior.value, "function_association", [])
        content {
          event_type   = fn.value.event_type
          function_arn = fn.value.function_arn
        }
      }

      viewer_protocol_policy = cache_behavior.value.viewer_protocol_policy
      min_ttl                = lookup(cache_behavior.value, "min_ttl", null)
      default_ttl            = lookup(cache_behavior.value, "default_ttl", null)
      max_ttl                = lookup(cache_behavior.value, "max_ttl", null)
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = var.minimum_protocol_version
  }

  restrictions {
    geo_restriction {
      restriction_type = var.restriction_type
      locations        = var.restriction_location
    }
  }

  dynamic "custom_error_response" {
    for_each = local.error_responses
    content {
      error_code            = custom_error_response.value.error_code
      response_code         = lookup(custom_error_response.value, "response_code", null)
      response_page_path    = lookup(custom_error_response.value, "response_page_path", null)
      error_caching_min_ttl = lookup(custom_error_response.value, "error_caching_min_ttl", null)
    }
  }

  web_acl_id = var.cloudfront_web_acl_id
}
