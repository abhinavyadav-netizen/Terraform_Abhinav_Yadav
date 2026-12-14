# Terraform Assignment – Flask + Express on AWS

**Name:** Abhinav Yadav

Deploying a Flask backend and an Express frontend on AWS with Terraform in three ways:

| Part | Folder | What Terraform creates |
|------|--------|------------------------|
| 1 | `part1-single-ec2/` | One EC2 instance running both Flask (5000) and Express (3000), configured by a user-data script |
| 2 | `part2-separate-ec2/` | Custom VPC, 2 public subnets, route table, security groups, and two EC2 instances (Flask and Express) |
| 3 | `part3-ecs/` | 2 ECR repositories (images built and pushed), VPC, subnets, route table, security groups, ECS Fargate cluster with 2 services, and an ALB that routes to the right service |

Terraform state of all three parts is kept in an **S3 backend** (bucket created by `bootstrap-s3-backend/`).

## The application

```
backend/    Flask app (port 5000)
            GET  /api     -> JSON list from data.json
            POST /submit  -> saves name + email in MongoDB Atlas (db flask_assignment, collection submissions)
frontend/   Express app (port 3000)
            GET  /        -> the form
            POST /        -> sends the form to Flask at BACKEND_URL/submit and shows
                             "Data submitted successfully" or the error on the same page
```

Both folders have a `Dockerfile` (used in Part 3).

## Project structure

```
Terraform_Abhinav_Yadav/
├── backend/                  # Flask app + Dockerfile
├── frontend/                 # Express app + Dockerfile
├── bootstrap-s3-backend/     # creates the S3 bucket for Terraform state
├── part1-single-ec2/         # main.tf, variables.tf, outputs.tf, backend.tf, user_data.sh.tftpl
├── part2-separate-ec2/       # main.tf, variables.tf, outputs.tf, backend.tf, 2 user-data scripts
└── part3-ecs/                # main.tf, variables.tf, outputs.tf, backend.tf
```

## Prerequisites

- Terraform (installed from the HashiCorp apt repository on Ubuntu 24.04)
- AWS CLI v2, configured with `aws configure` (region `ap-south-1`)
- Docker (Part 3 builds the images)
- A MongoDB Atlas connection string. Atlas Network Access must allow the AWS public IPs (I used `0.0.0.0/0` for this assignment).

```bash
# Terraform
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

aws configure
aws sts get-caller-identity
```

## Secrets

The MongoDB URI is a `sensitive` Terraform variable. In every part copy `terraform.tfvars.example` to
`terraform.tfvars` and put the real value there. `terraform.tfvars` is in `.gitignore`, so it is never pushed.
In Part 3 the URI is stored in SSM Parameter Store (SecureString) and injected into the Flask container as a secret.

## Step 0 – S3 backend for the state

```bash
cd bootstrap-s3-backend
terraform init
terraform apply          # creates bucket tf-assign-state-abhinav-yadav (versioning + encryption)
```

Each part has a `backend.tf`:

```hcl
terraform {
  backend "s3" {
    bucket       = "tf-assign-state-abhinav-yadav"
    key          = "part1-single-ec2/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true      # S3 native state locking
  }
}
```

## Part 1 – Single EC2 instance

```bash
cd part1-single-ec2
cp terraform.tfvars.example terraform.tfvars   # add MONGO URI
terraform init
terraform plan -out tfplan
terraform apply tfplan
terraform output
```

- Ubuntu 24.04 AMI (looked up with `data "aws_ami"`), `t3.micro`, default VPC.
- Security group opens 3000 and 5000.
- `user_data.sh.tftpl` installs Python 3 + venv and Node.js 20, clones this repository, installs the
  requirements, and creates two systemd services: `flask-backend` (gunicorn on 5000) and
  `express-frontend` (node on 3000, `BACKEND_URL=http://localhost:5000`).
- Open `http://<public_ip>:3000` (form) and `http://<public_ip>:5000/api` (JSON).

## Part 2 – Separate EC2 instances

```bash
cd part2-separate-ec2
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

- VPC `10.20.0.0/16`, two public subnets in two AZs, internet gateway and public route table.
- `frontend-sg`: port 3000 from the internet.
- `backend-sg`: port 5000 from the frontend security group (private traffic inside the VPC) and from the internet.
- The Flask instance is created first; its **private IP** is passed into the Express user-data as
  `BACKEND_URL`, so the two instances talk to each other inside the VPC.

## Part 3 – ECR + ECS Fargate + ALB

```bash
cd part3-ecs
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan -out tfplan
terraform apply tfplan
```

- `aws_ecr_repository` x2: `tf-assign-flask-backend`, `tf-assign-express-frontend`.
- `terraform_data` + `local-exec` logs in to ECR, builds both images and pushes them. The image tag is a
  hash of the source files, so changing the code builds a new image and updates the task definition.
- VPC `10.30.0.0/16`, two public subnets, IGW, route table. Tasks get a public IP, so no NAT gateway is needed.
- Security groups: ALB allows 80 from the internet; tasks allow 5000/3000 **only from the ALB**.
- ECS cluster `tf-assign-cluster` with two Fargate services (256 CPU / 512 MB, 1 task each).
- ALB listener on port 80:
  - default action → Express target group (port 3000)
  - rule `/api`, `/api/*`, `/submit` → Flask target group (port 5000)
- Express uses `BACKEND_URL=http://<alb-dns>`, so the form goes ALB → `/submit` → Flask → MongoDB Atlas.
- Logs go to CloudWatch log group `/ecs/tf-assign`.

## Clean up

Each part was destroyed after testing to avoid charges (ALB and Fargate are not free):

```bash
terraform destroy
```

To only stop Part 3 without deleting it: `terraform apply -var desired_count=0`.

## Useful commands

```bash
terraform fmt -recursive
terraform validate
terraform state list
aws ec2 get-console-output --instance-id <id> --output text   # see the user-data log
aws ecs describe-services --cluster tf-assign-cluster --services tf-assign-flask-service
```
