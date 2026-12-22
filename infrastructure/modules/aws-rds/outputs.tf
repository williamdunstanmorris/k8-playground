output "endpoint" {
  value = aws_db_instance.rds.endpoint
}

output "master_secret_arn" {
  value = aws_db_instance.rds.master_user_secret[0].secret_arn
}