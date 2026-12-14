output "state_bucket_name" {
  description = "Use this bucket name in backend.tf of each part"
  value       = aws_s3_bucket.tf_state.bucket
}

output "state_bucket_arn" {
  value = aws_s3_bucket.tf_state.arn
}
