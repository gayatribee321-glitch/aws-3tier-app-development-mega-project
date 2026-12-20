output "website_url" {
  description = "Open this in your browser (public ALB)"
  value       = "http://${aws_lb.public.dns_name}"
}

output "bastion_public_ip" {
  description = "SSH to this IP, then jump to private servers"
  value       = aws_instance.bastion.public_ip
}

output "internal_alb_dns" {
  description = "Internal ALB (only reachable inside VPC)"
  value       = aws_lb.internal.dns_name
}

output "rds_endpoint" {
  description = "Database endpoint (private)"
  value       = aws_db_instance.main.address
}

output "rds_secret_arn" {
  description = "Secrets Manager ARN that holds the DB password"
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}
