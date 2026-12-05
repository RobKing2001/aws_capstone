# AWS Capstone Terraform deployment

This root configuration builds the capstone path: a public HTTP Application Load Balancer, PHP instances in private subnets managed by an Auto Scaling group, and a private MySQL RDS database. It creates the three security groups and enables RDS-managed master credentials in Secrets Manager. The lab VPC, public/private subnet pairs, DB subnet group, `Project-LT`, and EC2 instance profile are supplied as inputs or looked up from the lab account.

## Before deployment

Copy `terraform.tfvars.example` to `terraform.tfvars` and replace the sample subnet, VPC, region, database subnet group, and instance profile values with the Academy lab values. Ensure public subnets have internet routing for the ALB and private subnets have outbound access (existing NAT or endpoints) for package installation and Secrets Manager. The ALB and app inputs should span at least two Availability Zones. The DB subnet group must use private subnets.

The root uses the lab's `Project-LT` AMI and explicitly reproduces its application archive download in the derived launch template's startup script, because EC2 does not inherit the original template's user data. Bootstrap installs Apache, PHP, `php-mysqlnd`, downloads the Academy `Example.zip`, and replaces the package's `get-parameters.php` lookup to read the RDS-managed master secret. The secret supplies username/password; Terraform supplies the endpoint and database name because RDS-managed master secrets omit endpoint details. The app queries `countrydata_final` in database `countries`. The supplied SQL dump creates that table but does not create/select a database, so import it into `countries` after RDS is reachable using the command in the application module README. Verify the app health URL and set `health_check_path` accordingly.

## IAM and access

No IAM roles, users, or policies are created or modified. The EC2 instance profile provided by the lab is attached to launched instances. It must permit `secretsmanager:GetSecretValue` on the generated secret ARN. If Academy does not grant that permission, the app cannot retrieve its credentials; document the missing permission and ask the instructor rather than embedding a password. A production role should use least privilege for that one secret and required KMS key, plus CloudWatch log/metric permissions if logging is enabled. Production administration should use Systems Manager Session Manager; this configuration does not open SSH. The database security group permits port 3306 only from the app security group; app HTTP accepts traffic only from the ALB security group.

RDS generates and manages the master password in Secrets Manager; Terraform does not set or store that password in state. Protect Terraform state as sensitive data because it still contains infrastructure details and secret ARNs; use encrypted, access-controlled remote state for a real deployment.

## Deploy and remove

From this directory, run `terraform init`, `terraform fmt -check -recursive`, `terraform validate`, and `terraform plan`. Review that the account, region, network IDs, instance sizes, and costs are expected before `terraform apply`. Open the printed `website_url` and verify the country query after importing the SQL dump. Terraform validation checks configuration, not Academy account permissions or app behavior.

When finished, run `terraform destroy` and confirm. With `skip_final_snapshot = true` (default), database teardown does not retain a final snapshot; set it to false and choose a unique snapshot identifier in `main.tf` if retention is required. Terminate resources promptly: EC2 instances, RDS, ALB, and any existing NAT gateway can incur charges. The lab networking and IAM resources are reused and not destroyed by this configuration.

## Tooling choice and limitations

Terraform was chosen because it describes AWS resources declaratively, supports repeatable plans, and makes the boundaries between reused Academy resources and created resources reviewable. AWS CloudFormation is the main AWS-native alternative; OpenTofu is a compatible open source alternative. The provided SQL import and PHP code adaptation are manual because the dump/app format and lab admin access are not supplied as stable inputs. HTTPS/custom domain, secret rotation, centralized logs and alarms, WAF, and production-grade database failover are outside this budget-conscious proof of concept.
