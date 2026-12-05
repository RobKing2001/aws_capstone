output "launch_template_id" {
  description = "ID of the derived application launch template."
  value       = aws_launch_template.app.id
}

output "launch_template_latest_version" {
  description = "Latest version of the derived launch template."
  value       = aws_launch_template.app.latest_version
}

output "autoscaling_group_name" {
  description = "Name of the application Auto Scaling group."
  value       = aws_autoscaling_group.app.name
}

output "autoscaling_policy_arn" {
  description = "ARN of the CPU target tracking policy."
  value       = aws_autoscaling_policy.cpu_target_tracking.arn
}
