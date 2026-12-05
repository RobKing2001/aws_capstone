# Step 3: PHP application servers and Auto Scaling

This standalone Terraform module creates a derived EC2 launch template, a private-subnet Auto Scaling group attached to the Step 2 ALB target group, and a target tracking policy based on average CPU use. It uses the Academy `Example-LT` as the source of the AMI, defaults to the required `t2.micro`, and bootstraps Apache/PHP dependencies on Amazon Linux 2023.

## Files

- `main.tf` — existing template lookup, derived template, ASG, and scaling policy.
- `variables.tf` / `outputs.tf` — teammate integration inputs and module outputs.
- `user_data.sh.tftpl` — instance bootstrap and restricted local copy of the DB secret.
- `terraform.tfvars.example` — values to replace with your lab outputs.

## Integration

1. Copy this folder into the combined Terraform root, or call it as a child module. Configure the AWS provider in the root for the same region/account as the lab.
2. Get the RDS-managed **Secrets Manager secret ARN**. The EC2 instance profile must allow `secretsmanager:GetSecretValue` on that ARN. The database security group must allow MySQL (3306) from the application security group.
3. Get the Step 2 **ALB target group ARN**, private application subnet IDs, and ALB security group ID. Set `alb_target_group_arn`, `private_subnet_ids`, and `app_security_group_ids`. The target group must use the app listener port (normally HTTP/80) and a health check path that returns success.
4. Set `iam_instance_profile_name` to the lab EC2 instance profile. Set `key_name` if admins require SSH through the approved access path.
5. Replace the example values in `terraform.tfvars.example` and save as `terraform.tfvars`; do not commit secret values. Run `terraform init`, `terraform fmt -check`, `terraform validate`, then review `terraform plan` before applying.

Example child-module call:

```hcl
module "step3_app" {
  source                    = "./step3"
  aws_region                = var.aws_region
  iam_instance_profile_name = var.lab_instance_profile_name
  private_subnet_ids        = module.network.private_app_subnet_ids
  app_security_group_ids    = [module.network.app_security_group_id]
  alb_target_group_arn      = module.step2.target_group_arn
  db_secret_arn             = module.step1.db_secret_arn
  db_host                   = module.step1.db_endpoint
  db_name                   = var.db_name
}
```

Change output names to match your teammates' modules. All modules must use the same AWS provider configuration and VPC.

## Application and secret caveats

The lab says `Example-LT` already contains the unpacked PHP resources and SQL dump. This module derives a new template from that template's **AMI ID** so it can add bootstrap user data; it does not clone all launch-template settings or inherit the source template's user data. Verify the source template's AMI and inspect where the PHP files reside before applying. If they are not already in `/var/www/html`, set `app_source_dir` to their path on that AMI. If the AMI relies on settings from the original template's user data, merge those required commands into `user_data.sh.tftpl`.

At boot, the script installs Apache, PHP, `mysqli`, and (optionally) the MariaDB client, downloads and unpacks the Academy `Example.zip` application, and retrieves the RDS-managed master secret to `/etc/capstone-app/db-secret.json` with root/apache ownership and mode `0640`. Amazon Linux 2023 already provides `curl-minimal`; the bootstrap uses its `curl` command without installing the conflicting `curl` package. The RDS-managed secret contains the database username and password; Terraform passes the private endpoint and database name separately because the RDS-managed secret does not include endpoint details. Bootstrap replaces the package's `get-parameters.php` lookup so the app reads these values. The supplied app queries `countrydata_final` in the `countries` database. The ASG uses the latest launch-template version for future instances and replaces instances that fail ELB health checks. The Academy role does not allow Terraform to start an explicit instance refresh.

The supplied `Countrydatadump.sql` contains the `countrydata_final` table but no `CREATE DATABASE` or `USE` statement. After RDS is available, import it into the Terraform-created `countries` database using an approved admin workstation: retrieve `username` and `password` from the created secret, then run `mysql -h <RDS endpoint> -u <secret username> -p countries < Countrydatadump.sql`. The `-p` option prompts for the password; do not put it directly in the command or a committed file.

## Networking, access, and lab limits

- The ASG spans the private subnets you pass. Provide at least two subnets in distinct AZs; use all provisioned subnet pairs as required by your team architecture.
- The app security group must allow inbound HTTP from the ALB security group. Allow SSH only from the approved administrator source. Do not assign public IPs to app instances.
- Private instances need outbound access to package repositories and Secrets Manager, usually through the lab's existing NAT or endpoints. This module does not create networking, security groups, endpoints, or IAM roles.
- Defaults are 2 desired/minimum instances, 3 maximum, and a 50% CPU target. Adjust for the lab budget and demonstration. The lab warns that running instances and NAT gateways consume budget.
- AWS Academy may restrict Terraform actions or API permissions. Validation cannot confirm that every action is allowed in the lab account.

## Validation

Terraform CLI was not available in the authoring environment, so `terraform validate` could not be run here. After adding the module to your team's provider configuration, run `terraform init`, `terraform fmt -check`, and `terraform validate`.
