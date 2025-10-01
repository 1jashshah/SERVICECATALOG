output "rds_endpoint" {
  description = "The connection endpoint for the RDS instance"
  value       = aws_db_instance.rds_instance.endpoint
}

output "rds_arn" {
  description = "ARN of the RDS instance"
  value       = aws_db_instance.rds_instance.arn
}

output "rds_name" {
  description = "Database name"
  value       = aws_db_instance.rds_instance.db_name
}
