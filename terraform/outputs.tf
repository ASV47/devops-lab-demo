output "bucket_name" {
  description = "Name of the S3 bucket that was created."
  value       = aws_s3_bucket.demo.id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket."
  value       = aws_s3_bucket.demo.arn
}

output "role_arn" {
  description = "ARN of the IAM role allowed to read and write the bucket."
  value       = aws_iam_role.bucket_rw.arn
}

output "instance_profile_name" {
  description = "Instance profile that attaches the role to an EC2 instance."
  value       = aws_iam_instance_profile.bucket_rw.name
}

output "try_it" {
  description = "A command to prove the bucket exists after apply."
  value       = "aws s3 ls s3://${aws_s3_bucket.demo.id}"
}
