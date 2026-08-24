output "cf_domain_name" {
  description = "CloudFront Domain Name"
  value       = var.module_enabled ? aws_cloudfront_distribution.default[0].domain_name : null
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID. Publish this (for example to SSM) so deploy tooling can find the distribution without string-matching the comment field."
  value       = var.module_enabled ? aws_cloudfront_distribution.default[0].id : null
}

output "cloudfront_distribution_arn" {
  description = "CloudFront distribution ARN"
  value       = var.module_enabled ? aws_cloudfront_distribution.default[0].arn : null
}

output "cloudfront_origin_access_control_id" {
  description = "Origin Access Control ID, when use_origin_access_control is true"
  value       = try(aws_cloudfront_origin_access_control.default[0].id, null)
}

output "cloudfront_key_group_ids" {
  description = "Trusted key group IDs, keyed by the name given in trusted_key_groups"
  value       = { for k, kg in aws_cloudfront_key_group.default : k => kg.id }
}
