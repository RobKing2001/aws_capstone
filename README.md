# AWS Capstone: Example Social Research Organization

This repository contains the Terraform proof of concept for hosting the customer’s PHP country-data site on AWS Academy infrastructure. The site is served through a public Application Load Balancer (ALB); PHP application servers run in private subnets in an Auto Scaling group; MySQL runs in a private RDS instance. RDS manages its master credentials in Secrets Manager.

See [INFRASTRUCTURE.md](INFRASTRUCTURE.md) for the deployed topology, resource IDs, and security-group paths. The root Terraform configuration is in [`terraform/`](terraform/README.md); the app tier module is in [`application-server-in-ASG/`](application-server-in-ASG/README.md).

## Requirements and how this design meets them

| Project requirement | Implementation |
| --- | --- |
| Public load balancer | Internet-facing ALB with HTTP listener on port 80 and an app target group. |
| Reachable PHP application | Launch template bootstraps Apache/PHP and downloads the provided `Example.zip`. ALB targets must report healthy; see the live status below. |
| App servers private and across AZs | Auto Scaling group uses the two private app subnets in `us-east-1a` and `us-east-1b`; instances have no public IPs. |
| Auto Scaling | `t2.micro` launch template, desired/minimum capacity 2, maximum 3, ELB health checks, and CPU target tracking at 50%. |
| RDS MySQL | Private, encrypted MySQL 8 RDS instance in the provided DB subnet group, database name `countries`. |
| Secrets Manager | RDS manages the master password and stores it in its RDS-managed Secrets Manager secret. The EC2 profile retrieves the secret at boot. |
| Database not public | RDS has `PubliclyAccessible = false`; its security group accepts MySQL only from the app security group. |
| Use existing lab services | Reuses the Academy VPC/subnets, DB subnet group, `Project-LT` AMI, and `Inventory-App-Role` instance profile. Terraform does not create or modify IAM roles, users, or policies. |
| Import country data | `Countrydatadump.sql` is a manual import step into `countries`. The dump creates `countrydata_final` but contains no `CREATE DATABASE` or `USE` statement. The import status must be verified before the demo. |

## Current deployment status

Last checked in `us-east-1`: the RDS instance was available with an active RDS-managed secret; the ASG had two in-service instances; both ALB targets were healthy. The ALB URL is [http://capstone-alb-1121388858.us-east-1.elb.amazonaws.com](http://capstone-alb-1121388858.us-east-1.elb.amazonaws.com).

The app infrastructure is deployed, but the imported data status has not been verified. Until `Countrydatadump.sql` is imported, the site can serve its PHP pages but country queries may return no data or a database error.

## Deploy or update

Credentials are temporary AWS Academy credentials and should remain in the local AWS CLI profile, not in this repository. From the repository root:

```powershell
git pull origin main
Set-Location .\terraform
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
terraform plan -out capstone.tfplan
terraform apply capstone.tfplan
```

Review the plan before applying. It should target `us-east-1` and the capstone VPC. Stop and investigate if it proposes replacing or destroying the RDS database. For existing app instances, Auto Scaling replaces those that fail ELB health checks and launches replacements from the latest launch-template version. The Academy role does not allow Terraform to call `autoscaling:StartInstanceRefresh`, so this configuration does not request an explicit refresh.

Useful outputs:

```powershell
terraform output website_url
terraform output db_endpoint
terraform output autoscaling_group_name
```

The secret ARN output is marked sensitive. Retrieve its value from the RDS database’s **Master credentials ARN** in the RDS console or Secrets Manager; do not paste the password into code or chat.

## Import the SQL dump

Wait for RDS to report `available`. In the RDS console, open `capstone-mysql`, find **Master credentials ARN**, and retrieve the username and password from that RDS-managed secret. With the MySQL client installed, run this from **Command Prompt** (not PowerShell, which handles `<` differently):

```cmd
mysql.exe -h capstone-mysql.cnouiat2qhxo.us-east-1.rds.amazonaws.com -u admin -p countries < C:\Users\sord0\Downloads\Countrydatadump.sql
```

Enter the secret password at the prompt. The database argument `countries` selects the target database for this table-only dump. Verify the import by querying `SELECT COUNT(*) FROM countrydata_final;` from an approved MySQL client. Do not include the password in the command line or save it in a tracked file.

## Demo checklist

1. Confirm the ALB target group has two healthy targets and open the website URL.
2. Show the country-data query page and a query result after the SQL import.
3. Explain that the ALB is public while app instances and RDS are private.
4. Show that HTTP reaches the app only through the ALB security group, and MySQL reaches RDS only from the app security group.
5. Explain that RDS manages its master password in Secrets Manager and the app reads it using the supplied EC2 instance profile.
6. Mention the Academy IAM limit, manual SQL import, single-AZ RDS choice, and the production improvements below.

The presentation is expected to run 5–7 minutes. Capture any evidence needed for the live demo during preparation; the instructor’s submission checklist says to submit the presentation and IaC files, not screenshots.

## Presentation questions to prepare for

**Why an ALB and Auto Scaling group?** The ALB provides one public entry point and health checks. The ASG runs app instances in two AZs and replaces instances that fail ELB health checks.

**Why keep app and database instances private?** Only the ALB accepts public web traffic. The app security group accepts HTTP only from the ALB security group; the DB security group accepts port 3306 only from the app security group.

**How are credentials handled?** RDS generates and manages the master password in Secrets Manager. The app instance profile retrieves the secret at startup. The endpoint and database name are supplied separately because the RDS-managed secret contains credentials, not endpoint details.

**Why was the SQL import not automated?** The supplied dump is a one-time table dump and the Academy environment constrains administrative access. The documented MySQL client import is easy to review and run after RDS is available.

**What are the main trade-offs?** The proof of concept uses HTTP, single-AZ RDS, the RDS master account for the app, and no centralized alarms/logging. These keep the lab implementation small, but they are not recommended production defaults.

**What would you improve for production?** Use HTTPS and a custom domain, create a least-privileged database application user, use a dedicated app secret or IAM database authentication, add monitoring/logging/alarms and WAF, and evaluate Multi-AZ RDS with a tested backup/restore and migration process.

**Why Terraform?** Terraform makes the requested AWS resources and their dependencies reviewable and repeatable. CloudFormation is the AWS-native alternative; OpenTofu is a compatible open source alternative.

## Costs and cleanup

The ALB, two running EC2 instances, RDS, and the existing NAT gateway incur costs while running. The RDS instance is single-AZ (`db_multi_az = false`) to fit the Academy budget; app compute and ALB span two AZs. When the project is finished, run `terraform destroy` from `terraform/` and confirm the plan. The default `skip_final_snapshot = true` means destroying RDS does not retain a final snapshot. The pre-provisioned VPC, subnets, DB subnet group, IAM profile, and NAT gateway are reused and are not destroyed by this Terraform configuration.

## Repository contents

- `terraform/` — complete root configuration, sample lab inputs, and deployment guide.
- `application-server-in-ASG/` — reusable app launch-template and ASG module with bootstrap script.
- `INFRASTRUCTURE.md` — topology, traffic flow, and deployed resource details.
