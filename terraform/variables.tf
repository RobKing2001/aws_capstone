variable "aws_region" {
  type        = string
  description = "Region of the Academy lab."
}
variable "vpc_id" {
  type        = string
  description = "Pre-provisioned lab VPC ID."
}
variable "public_subnet_ids" {
  type        = list(string)
  description = "At least two public subnets for the ALB."
  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "Supply at least two public subnets."
  }
}
variable "private_app_subnet_ids" {
  type        = list(string)
  description = "At least two private app subnets."
  validation {
    condition     = length(var.private_app_subnet_ids) >= 2
    error_message = "Supply at least two private app subnets."
  }
}
variable "db_subnet_group_name" {
  type        = string
  description = "Lab-provided DB subnet group name."
}
variable "iam_instance_profile_name" {
  type        = string
  description = "Lab EC2 instance profile; requires secretsmanager:GetSecretValue for the RDS-managed secret."
}
variable "example_launch_template_name" {
  type    = string
  default = "Project-LT"
}
variable "app_archive_url" {
  type        = string
  description = "Academy-provided PHP application archive URL."
  default     = "https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACACAD-3-113230/22-lab-Capstone-project/s3/Example.zip"
}
variable "name_prefix" {
  type    = string
  default = "capstone"
}
variable "db_name" {
  type    = string
  default = "countries"
}
variable "db_username" {
  type    = string
  default = "admin"
}
variable "mysql_engine_version" {
  type    = string
  default = "8.0"
}
variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}
variable "db_allocated_storage" {
  type    = number
  default = 20
}
variable "db_max_allocated_storage" {
  type    = number
  default = 40
}
variable "db_multi_az" {
  type        = bool
  default     = false
  description = "May cost more or be unsupported in Academy."
}
variable "db_backup_retention_days" {
  type    = number
  default = 1
}
variable "skip_final_snapshot" {
  type        = bool
  default     = true
  description = "Set false when retaining a final snapshot is required."
}
variable "instance_type" {
  type    = string
  default = "t2.micro"
}
variable "min_size" {
  type    = number
  default = 2
}
variable "desired_capacity" {
  type    = number
  default = 2
}
variable "max_size" {
  type    = number
  default = 3
}
variable "health_check_path" {
  type    = string
  default = "/"
}
variable "app_source_dir" {
  type    = string
  default = ""
}
variable "tags" {
  type    = map(string)
  default = {}
}
