# Terraform Outputs

output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "ecr_repository_uri" {
  description = "ECR repository URI"
  value       = aws_ecr_repository.main.repository_url
}

output "blue_target_group_arn" {
  description = "Blue target group ARN"
  value       = aws_lb_target_group.blue.arn
}

output "green_target_group_arn" {
  description = "Green target group ARN"
  value       = aws_lb_target_group.green.arn
}

output "deployment_log_bucket" {
  description = "S3 bucket for deployment logs"
  value       = aws_s3_bucket.deployment_logs.id
}
