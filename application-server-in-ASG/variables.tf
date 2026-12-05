variable "aws_region" {
  description = "Region containing the Academy lab resources, used for Secrets Manager lookup."
  type        = string
}

variable "example_launch_template_name" {
  description = "Existing Academy-provided template whose AMI is reused."
  type        = string
  default     = "Project-LT"
}

variable "name_prefix" {
  description = "Prefix for resources created by this module."
  type        = string
  default     = "capstone-step3"
}

variable "instance_type" {
  description = "Application server size required by the assignment."
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "Existing EC2 key pair name for administrator SSH access."
  type        = string
  default     = null
  nullable    = true
}

variable "iam_instance_profile_name" {
  description = "Name of the Academy-provided EC2 instance profile; it must read the DB secret."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private application subnet IDs across at least two Availability Zones."
  type        = list(string)
  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "Provide at least two private subnet IDs in distinct Availability Zones."
  }
}

variable "app_security_group_ids" {
  description = "Application EC2 security group IDs; allow app traffic from the ALB security group."
  type        = list(string)
}

variable "alb_target_group_arn" {
  description = "Step 2 ALB target group ARN, not the load balancer ARN."
  type        = string
}

variable "db_secret_arn" {
  description = "Step 1 Secrets Manager ARN containing RDS connection details."
  type        = string
}

variable "db_host" {
  description = "Private RDS endpoint; RDS-managed master secrets do not include the endpoint."
  type        = string
}

variable "db_name" {
  description = "Application database name."
  type        = string
}

variable "app_document_root" {
  description = "Apache document root used by the application."
  type        = string
  default     = "/var/www/html"
}

variable "app_source_dir" {
  description = "Application directory on the AMI to copy into the document root; empty skips copying."
  type        = string
  default     = ""
}

variable "app_archive_url" {
  description = "Public URL for the provided PHP application archive."
  type        = string
  default     = "https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACACAD-3-113230/22-lab-Capstone-project/s3/Example.zip"
}

variable "install_mysql_client" {
  description = "Install a MySQL client package for operational checks and data import workflows."
  type        = bool
  default     = true
}

variable "min_size" {
  type        = number
  description = "Minimum ASG capacity."
  default     = 2
}

variable "desired_capacity" {
  type        = number
  description = "Initial ASG capacity."
  default     = 2
}

variable "max_size" {
  type        = number
  description = "Maximum ASG capacity."
  default     = 3
}

variable "target_cpu_utilization" {
  type        = number
  description = "Target average CPU utilization percentage for target tracking."
  default     = 50
  validation {
    condition     = var.target_cpu_utilization > 0 && var.target_cpu_utilization <= 100
    error_message = "CPU target must be greater than 0 and at most 100."
  }
}

variable "health_check_grace_period" {
  type        = number
  description = "Seconds allowed for initialization before ELB health checks affect ASG health."
  default     = 180
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to resources and launched instances."
  default     = {}
}
