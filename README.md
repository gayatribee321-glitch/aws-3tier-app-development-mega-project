# 3-Tier App Development - AWS Mega Project

**3 Tier App Development AWS Mega Project**: a highly available 3-tier web application on AWS, built fully with Terraform (Infrastructure as Code).

![Architecture](docs/architecture.png)

## What is built

| Tier | What | Where |
|------|------|-------|
| Web tier | Nginx on EC2 (Auto Scaling, 2 to 4) behind a **public** Application Load Balancer | Public subnets 1 and 2 |
| Application tier | Python app on EC2 (Auto Scaling, 2 to 4) behind an **internal** Application Load Balancer | Private subnets 1 and 2 |
| Database tier | Amazon RDS MySQL | Private subnets 3 and 4 |

Other parts:
- **VPC** `10.0.0.0/16` in `us-east-1`, across 2 Availability Zones (`us-east-1a`, `us-east-1b`)
- **Internet Gateway** for public subnets
- **NAT Gateway** so private app servers can download updates (no inbound internet access)
- **Bastion host** to SSH into private servers (only from my IP)
- **Security groups** per tier: `webserver-sg`, `appserver-sg`, `database-sg`
- **Route tables**: `public-rtb` (to Internet Gateway), `private-rtb` (to NAT Gateway), `db-rtb` (no internet route)
- **Secrets**: RDS password is created by AWS and kept in Secrets Manager. No password in code.

## Traffic flow

```
User -> Internet Gateway -> Public ALB -> Web EC2 (Nginx)
     -> Internal ALB -> App EC2 (port 8080) -> RDS MySQL (port 3306)
```

Each security group only allows traffic from the tier before it:

| Security group | Allows |
|----------------|--------|
| public-alb-sg | HTTP 80 from internet |
| webserver-sg | HTTP 80 from public ALB, SSH from bastion |
| internal-alb-sg | HTTP 80 from webserver-sg |
| appserver-sg | 8080 from internal ALB, SSH from bastion |
| database-sg | MySQL 3306 from appserver-sg only |
| bastion-sg | SSH 22 from my IP only |

## Project files

```
.
├── provider.tf               # AWS provider + latest Amazon Linux AMI
├── variables.tf              # all inputs (CIDRs, instance type, etc.)
├── vpc.tf                    # VPC, subnets, IGW, NAT, route tables
├── security-groups.tf        # all security groups
├── alb.tf                    # public ALB + internal ALB + target groups
├── asg.tf                    # launch templates + auto scaling groups
├── bastion.tf                # bastion host
├── rds.tf                    # RDS MySQL + subnet group
├── outputs.tf                # website URL, bastion IP, etc.
├── terraform.tfvars.example  # example values
└── scripts/
    ├── web_user_data.sh      # installs Nginx
    └── app_user_data.sh      # starts the app server
```

## How to run

Needs: Terraform >= 1.5, AWS CLI configured (`aws configure`), and an existing EC2 key pair.

```bash
git clone https://github.com/<your-username>/aws-3tier-app-development-mega-project.git
cd aws-3tier-app-development-mega-project

cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars: set key_name and my_ip_cidr

terraform init
terraform plan
terraform apply
```

Wait about 10 minutes (RDS takes the longest). Then open the `website_url` from the output.

- `http://<website_url>/` shows the web tier page
- `http://<website_url>/api/` goes through the internal ALB to the app tier and shows the DB host

### SSH to a private server through the bastion

```bash
ssh -A -i my-keypair.pem ec2-user@<bastion_public_ip>
# from the bastion:
ssh ec2-user@<private-ip-of-app-server>
```

## Clean up (important, to avoid AWS bill)

```bash
terraform destroy
```

NAT Gateway, ALBs and RDS cost money while running.

## Design decisions (for interview)

- **Why 3 tiers?** Each layer scales and is secured separately. A problem in one tier does not expose the others.
- **Why 2 AZs?** If one AZ goes down, the other keeps the site running.
- **Why private subnets for app and DB?** They have no public IP, so nobody on the internet can reach them directly.
- **Why a NAT Gateway?** Private servers need outbound internet for updates, but must not accept inbound traffic.
- **Why security group references, not IP ranges?** Rules follow the servers even when Auto Scaling changes IPs.
- **Why an internal ALB?** The web tier talks to the app tier through a load balancer, so app servers can scale and fail without the web tier knowing.
- **Why `manage_master_user_password`?** The DB password never appears in code, state file, or GitHub.

## Possible improvements

- HTTPS with ACM certificate and Route 53 domain
- RDS `multi_az = true` for production
- One NAT Gateway per AZ
- Remote state in S3 with DynamoDB locking
- CI/CD with GitHub Actions (`terraform fmt`, `validate`, `tflint`, `checkov`)
- Split code into Terraform modules
