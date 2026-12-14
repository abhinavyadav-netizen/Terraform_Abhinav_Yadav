# Part 2: Flask and Express on TWO separate EC2 instances inside a custom VPC

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = var.project_name
      Part    = "part2-separate-ec2"
    }
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# ---------------- Networking ----------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-p2-vpc"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-p2-igw"
  }
}

resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-p2-public-${count.index + 1}"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_name}-p2-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# ---------------- Security groups ----------------
resource "aws_security_group" "frontend" {
  name        = "${var.project_name}-p2-frontend-sg"
  description = "Express frontend: port 3000 open to the internet"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Express from internet"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-p2-frontend-sg"
  }
}

resource "aws_security_group" "backend" {
  name        = "${var.project_name}-p2-backend-sg"
  description = "Flask backend: port 5000 from the frontend SG and from the internet"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Flask from the Express instance (private traffic inside the VPC)"
    from_port       = 5000
    to_port         = 5000
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend.id]
  }

  ingress {
    description = "Flask public access"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-p2-backend-sg"
  }
}

# ---------------- EC2 instances ----------------
resource "aws_instance" "backend" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.backend.id]

  user_data = templatefile("${path.module}/user_data_backend.sh.tftpl", {
    repo_url    = var.repo_url
    repo_branch = var.repo_branch
    mongo_uri   = var.mongo_uri
    db_name     = var.db_name
  })
  user_data_replace_on_change = true

  tags = {
    Name = "${var.project_name}-p2-flask-backend"
  }
}

resource "aws_instance" "frontend" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[1].id
  vpc_security_group_ids = [aws_security_group.frontend.id]

  # the frontend talks to Flask over the private IP inside the VPC
  user_data = templatefile("${path.module}/user_data_frontend.sh.tftpl", {
    repo_url    = var.repo_url
    repo_branch = var.repo_branch
    backend_url = "http://${aws_instance.backend.private_ip}:5000"
  })
  user_data_replace_on_change = true

  tags = {
    Name = "${var.project_name}-p2-express-frontend"
  }
}
