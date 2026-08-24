resource "aws_cloudfront_public_key" "default" {
  for_each = { for kg in var.trusted_key_groups : kg.name => kg }

  name        = "${var.name}-${each.value.name}"
  comment     = "Managed by Terraform for ${var.name}"
  encoded_key = each.value.public_key_contents
}

resource "aws_cloudfront_key_group" "default" {
  for_each = { for kg in var.trusted_key_groups : kg.name => kg }

  name    = "${var.name}-${each.value.name}"
  comment = "Managed by Terraform for ${var.name}"
  items   = [aws_cloudfront_public_key.default[each.key].id]
}
