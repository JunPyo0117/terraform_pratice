terraform {
  required_version = ">= 1.1"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.26.0"
    }
  }
}

provider "aws" {}

resource "aws_s3_bucket" "demo_bucket" {
  bucket_prefix = "demo-bucket"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "block_public_access" {
  bucket = aws_s3_bucket.demo_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "demo_object" {
  bucket       = aws_s3_bucket.demo_bucket.id
  key          = "index.html"
  content      = "Hello World!"
  content_type = "text/html"
}

moved {
  from = aws_s3_object.demo_index
  to   = aws_s3_object.demo_object
}

resource "aws_cloudfront_origin_access_control" "demo_oac" {
  name                              = "demo-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

data "aws_cloudfront_cache_policy" "demo_cache_policy" {
  name = "Managed-CachingOptimized"
}

resource "aws_cloudfront_distribution" "demo_cf" {
  enabled             = true
  default_root_object = aws_s3_object.demo_object.key

  origin {
    origin_id                = aws_s3_bucket.demo_bucket.id
    domain_name              = aws_s3_bucket.demo_bucket.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.demo_oac.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = data.aws_cloudfront_cache_policy.demo_cache_policy.id
    target_origin_id       = aws_s3_bucket.demo_bucket.id
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

data "aws_iam_policy_document" "demo_policy_document" {
  statement {
    sid       = "AllowCloudFrontRead"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.demo_bucket.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [aws_cloudfront_distribution.demo_cf.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "bucket_policy" {
  bucket = aws_s3_bucket.demo_bucket.id
  policy = data.aws_iam_policy_document.demo_policy_document.json

  depends_on = [aws_s3_bucket_public_access_block.block_public_access]
}

moved {
  from = aws_s3_bucket_policy.demo_cloudfront_read
  to   = aws_s3_bucket_policy.bucket_policy
}

output "cloudfront_url" {
  value = "https://${aws_cloudfront_distribution.demo_cf.domain_name}"
}
