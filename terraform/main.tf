terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0, < 7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.5, < 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  name = var.name_prefix
  tags = merge(var.tags, { Project = "AWS Capstone", ManagedBy = "Terraform" })
}

data "aws_vpc" "lab" {
  id = var.vpc_id
}

resource "aws_security_group" "alb" {
  name_prefix = "${local.name}-alb-"
  description = "Public HTTP ingress to capstone ALB"
  vpc_id      = data.aws_vpc.lab.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.tags
}

resource "aws_security_group" "app" {
  name_prefix = "${local.name}-app-"
  description = "Private PHP app tier; HTTP only from ALB"
  vpc_id      = data.aws_vpc.lab.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.tags
}

resource "aws_security_group" "db" {
  name_prefix = "${local.name}-db-"
  description = "MySQL access only from PHP app tier"
  vpc_id      = data.aws_vpc.lab.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = local.tags
}

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "aws_secretsmanager_secret" "db" {
  name_prefix = "${local.name}-db-"
  description = "MySQL connection details for capstone application"
  tags        = local.tags
}

resource "aws_db_instance" "mysql" {
  identifier                 = "${local.name}-mysql"
  engine                     = "mysql"
  engine_version             = var.mysql_engine_version
  instance_class             = var.db_instance_class
  allocated_storage          = var.db_allocated_storage
  max_allocated_storage      = var.db_max_allocated_storage
  db_name                    = var.db_name
  username                   = var.db_username
  password                   = random_password.db.result
  port                       = 3306
  db_subnet_group_name       = var.db_subnet_group_name
  vpc_security_group_ids     = [aws_security_group.db.id]
  publicly_accessible        = false
  multi_az                   = var.db_multi_az
  storage_encrypted          = true
  backup_retention_period    = var.db_backup_retention_days
  auto_minor_version_upgrade = true
  apply_immediately          = false
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "${local.name}-final"
  deletion_protection        = false
  tags                       = local.tags
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    host     = aws_db_instance.mysql.address
    port     = 3306
    username = var.db_username
    password = random_password.db.result
    database = var.db_name
  })
}

resource "aws_lb" "app" {
  name               = substr("${local.name}-alb", 0, 32)
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids
  tags               = local.tags
}

resource "aws_lb_target_group" "app" {
  name        = substr("${local.name}-tg", 0, 32)
  port        = 80
  protocol    = "HTTP"
  vpc_id      = data.aws_vpc.lab.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = var.health_check_path
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
  tags = local.tags
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

module "app" {
  source                       = "../application-server-in-ASG"
  aws_region                   = var.aws_region
  name_prefix                  = local.name
  example_launch_template_name = var.example_launch_template_name
  app_archive_url              = var.app_archive_url
  iam_instance_profile_name    = var.iam_instance_profile_name
  private_subnet_ids           = var.private_app_subnet_ids
  app_security_group_ids       = [aws_security_group.app.id]
  alb_target_group_arn         = aws_lb_target_group.app.arn
  db_secret_arn                = aws_secretsmanager_secret.db.arn
  instance_type                = var.instance_type
  min_size                     = var.min_size
  desired_capacity             = var.desired_capacity
  max_size                     = var.max_size
  app_source_dir               = var.app_source_dir
  depends_on                   = [aws_lb_listener.http]
  tags                         = local.tags
}
