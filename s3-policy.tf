# Two separate documents on purpose.
#
# The OAC statement has to reference aws_cloudfront_distribution.default[0].arn,
# and Terraform builds the dependency graph statically -- so putting it in the same
# document as the OAI statements (even behind a dynamic block with for_each = [])
# makes the OAI policy depend on the distribution. Every distribution change then
# defers the document to apply time and rewrites the bucket policy with identical
# content. Keeping them apart means the OAI path has no distribution dependency and
# shows no diff.

data "aws_iam_policy_document" "s3_policy" {
  count = var.module_enabled && local.use_oai ? 1 : 0

  statement {
    actions   = ["s3:GetObject"]
    resources = ["${data.aws_s3_bucket.selected[0].arn}/*"]

    principals {
      type        = "AWS"
      identifiers = [aws_cloudfront_origin_access_identity.default[0].iam_arn]
    }
  }

  statement {
    # ListBucket is what makes S3 answer 404 rather than 403 for a missing key,
    # which is what makes the custom_error_response fire at all. Do not remove.
    actions   = ["s3:ListBucket"]
    resources = [data.aws_s3_bucket.selected[0].arn]

    principals {
      type        = "AWS"
      identifiers = [aws_cloudfront_origin_access_identity.default[0].iam_arn]
    }
  }

  statement {
    sid     = "ForceSSLOnlyAccess"
    effect  = "Deny"
    actions = ["s3:*"]
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
    resources = [data.aws_s3_bucket.selected[0].arn, "${data.aws_s3_bucket.selected[0].arn}/*"]
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = [false]
    }
  }
}

data "aws_iam_policy_document" "s3_policy_oac" {
  count = var.module_enabled && var.use_origin_access_control ? 1 : 0

  statement {
    sid       = "AllowCloudFrontServicePrincipalReadOnly"
    actions   = ["s3:GetObject", "s3:ListBucket"]
    resources = [data.aws_s3_bucket.selected[0].arn, "${data.aws_s3_bucket.selected[0].arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.default[0].arn]
    }
  }

  statement {
    sid     = "ForceSSLOnlyAccess"
    effect  = "Deny"
    actions = ["s3:*"]
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
    resources = [data.aws_s3_bucket.selected[0].arn, "${data.aws_s3_bucket.selected[0].arn}/*"]
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = [false]
    }
  }
}

resource "aws_s3_bucket_policy" "oai" {
  count = var.module_enabled ? 1 : 0

  bucket = var.s3_bucket_id
  policy = local.use_oai ? one(data.aws_iam_policy_document.s3_policy[*].json) : one(data.aws_iam_policy_document.s3_policy_oac[*].json)
}
