data "aws_caller_identity" "current" {}

locals {
  # S3 bucket names are globally unique, so default to the account ID.
  bucket_name = var.bucket_name != "" ? var.bucket_name : "${var.project_name}-${data.aws_caller_identity.current.account_id}"

  tags = {
    Project   = var.project_name
    Purpose   = "learning-lab"
    ManagedBy = "terraform"
  }
}

# ---------------------------------------------------------------------------
# A private, versioned, encrypted S3 bucket
# ---------------------------------------------------------------------------

resource "aws_s3_bucket" "demo" {
  bucket = local.bucket_name
}

resource "aws_s3_bucket_versioning" "demo" {
  bucket = aws_s3_bucket.demo.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "demo" {
  bucket = aws_s3_bucket.demo.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "demo" {
  bucket = aws_s3_bucket.demo.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ---------------------------------------------------------------------------
# An IAM role that can read and write that one bucket, and nothing else
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    sid     = "AllowEC2ToAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "bucket_rw" {
  name               = "${var.project_name}-bucket-rw"
  description        = "Lab role: read and write objects in the demo bucket"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

data "aws_iam_policy_document" "bucket_rw" {
  statement {
    sid       = "ListTheBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [aws_s3_bucket.demo.arn]
  }

  statement {
    sid       = "ReadWriteObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.demo.arn}/*"]
  }
}

resource "aws_iam_policy" "bucket_rw" {
  name        = "${var.project_name}-bucket-rw"
  description = "Read and write objects in the demo bucket only"
  policy      = data.aws_iam_policy_document.bucket_rw.json
}

resource "aws_iam_role_policy_attachment" "bucket_rw" {
  role       = aws_iam_role.bucket_rw.name
  policy_arn = aws_iam_policy.bucket_rw.arn
}

# An instance profile is how an EC2 instance would actually use the role.
resource "aws_iam_instance_profile" "bucket_rw" {
  name = "${var.project_name}-bucket-rw"
  role = aws_iam_role.bucket_rw.name
}
