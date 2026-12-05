# Built AWS infrastructure

This is the deployed capstone proof of concept in AWS Academy account `769156416385`, region `us-east-1`. Terraform reuses the lab network and app instance profile, then creates the ALB, app Auto Scaling group, RDS database, security groups, and launch template.

## Topology

```mermaid
flowchart LR
  Internet --> ALB[Public ALB<br/>HTTP 80]
  ALB --> TG[Target group<br/>HTTP 80 / health check /]
  subgraph VPC[Project VPC vpc-07b0f394d5f7e7d96 · 10.0.0.0/16]
    subgraph Public[Public subnets · AZ a and b]
      ALB
    end
    subgraph AppPrivate[Private app subnets · AZ a and b]
      TG --> ASG[Auto Scaling group<br/>2 desired · 2 min · 3 max]
      ASG --> EC2[PHP / Apache EC2 instances<br/>Project-LT AMI · t2.micro]
    end
    subgraph DBPrivate[Private DB subnets · AZ a and b]
      EC2 -->|MySQL 3306| RDS[(RDS MySQL<br/>countries · db.t3.micro)]
    end
  end
  RDS -. master credentials .-> SM[Secrets Manager<br/>RDS-managed secret]
  EC2 -. GetSecretValue via Inventory-App-Role .-> SM
```

## Reused lab infrastructure

| Item | Resource |
| --- | --- |
| VPC | `vpc-07b0f394d5f7e7d96` (`10.0.0.0/16`) |
| Public subnet, `us-east-1a` | `subnet-0e6f160ee28d97b25` (`10.0.1.0/24`) |
| Public subnet, `us-east-1b` | `subnet-01c971a0ba871658a` (`10.0.2.0/24`) |
| Private app subnet, `us-east-1a` | `subnet-0d95ad02191312c6c` (`10.0.3.0/24`) |
| Private app subnet, `us-east-1b` | `subnet-0aa4bdf3427b71964` (`10.0.4.0/24`) |
| DB subnet group | `c228820a5768070l18938073t1w769156416385-dbsubnetgroup-u96cu6mi9qvt` |
| Private DB subnets | `subnet-06d71fc3b76d48c85` (`us-east-1a`), `subnet-0aef52f39d921ee87` (`us-east-1b`) |
| Source launch template | `Project-LT` (`lt-0844b65156ad9692f`), AMI `ami-03131b864b200af53` |
| EC2 instance profile | `Inventory-App-Role` |
| Private app-subnet egress | Existing NAT gateway route in the lab VPC |

The lab instance profile is not created or changed by this project. Its existing policy allows the app to retrieve the RDS-managed secret. No SSH ingress is opened.

## Terraform-managed resources

| Resource | Configuration / purpose |
| --- | --- |
| Public ALB | `capstone-alb-1121388858.us-east-1.elb.amazonaws.com`, HTTP listener on port 80 |
| Target group | `capstone-tg`, instance targets on port 80, `/` health check |
| App security group | Allows HTTP only from the ALB security group |
| ALB security group | Allows inbound HTTP/80 from the internet; forwards to the target group |
| DB security group | Allows MySQL/3306 only from the app security group |
| Derived launch template | `lt-0abd7ea4bbc0657d9`, currently version 2; `t2.micro`, `Project-LT` AMI, app bootstrap and `Inventory-App-Role` |
| Auto Scaling group | `capstone-asg`; desired/minimum 2, maximum 3; private subnets in two AZs; ELB health checks and CPU target tracking at 50% |
| RDS MySQL | `capstone-mysql`, `db.t3.micro`, database `countries`, encrypted storage, private, single-AZ |
| RDS-managed master secret | Generated and maintained by RDS in Secrets Manager; current secret status was `active` at last check. Do not put its value in Terraform files or this document. |

## Request and credential flow

1. A browser requests the public ALB over HTTP.
2. The ALB listener forwards requests to healthy EC2 targets on port 80.
3. Apache serves the PHP app downloaded from the Academy `Example.zip` archive at instance bootstrap.
4. The app’s replaced `get-parameters.php` reads the RDS-managed username/password from `/etc/capstone-app/db-secret.json`. The file is root-owned, group `apache`, and mode `0640`.
5. Terraform supplies the RDS endpoint and `countries` database name separately. RDS-managed master secrets do not contain the endpoint.
6. The app connects over MySQL/3306 to RDS. The DB security group accepts this only from the app security group.
7. `Countrydatadump.sql` adds the `countrydata_final` table to `countries`; the dump has no `CREATE DATABASE` or `USE` statement, so the import command must select `countries` explicitly.

## Current checks and limits

At the last AWS read-only check, RDS was `available`, its RDS-managed secret was `active`, the ASG had two `InService` instances, and both ALB targets were `healthy`. The displayed public URL is `http://capstone-alb-1121388858.us-east-1.elb.amazonaws.com`.

The SQL import has not been verified here. Check the database with `SELECT COUNT(*) FROM countrydata_final;` after importing the dump. App queries do not show country data until that table exists and has rows.

The AWS Academy role denies `autoscaling:StartInstanceRefresh`. Terraform therefore does not configure an explicit instance refresh. The ASG uses launch-template version 2 for new instances and replaces targets that fail ELB health checks. App and ALB span two AZs; the RDS instance is single-AZ to control lab cost. HTTPS, a custom domain, WAF, centralized logs/alarms, and an app-specific least-privileged DB user are outside this proof of concept.
