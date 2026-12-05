output "website_url" {
  value = "http://${aws_lb.app.dns_name}"
}
output "alb_dns_name" {
  value = aws_lb.app.dns_name
}
output "db_endpoint" {
  value = aws_db_instance.mysql.address
}
output "db_secret_arn" {
  value     = one(data.aws_db_instance.managed.master_user_secret[*].secret_arn)
  sensitive = true
}
output "app_security_group_id" {
  value = aws_security_group.app.id
}
output "autoscaling_group_name" {
  value = module.app.autoscaling_group_name
}
