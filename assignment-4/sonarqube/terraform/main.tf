# SonarQube EC2 Instance
# Provisions a t3.small instance with Docker and SonarQube

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "vpc_id" {
  description = "VPC ID from Assignment 3"
  type        = string
}

variable "private_subnet_id" {
  description = "Private subnet ID for SonarQube"
  type        = string
}

variable "jenkins_security_group_id" {
  description = "Jenkins agent security group for access"
  type        = string
}

variable "your_ip" {
  description = "Your IP address for access"
  type        = string
}

# Security Group for SonarQube
resource "aws_security_group" "sonarqube" {
  name_prefix = "sonarqube-"
  description = "Security group for SonarQube server"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    cidr_blocks     = ["${var.your_ip}/32"]
    description     = "SonarQube from your IP"
  }

  ingress {
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [var.jenkins_security_group_id]
    description     = "SonarQube from Jenkins agent"
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.your_ip}/32"]
    description = "SSH from your IP"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "sonarqube-sg"
  }
}

# SonarQube EC2 Instance
resource "aws_instance" "sonarqube" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.small"  # SonarQube requires at least t3.small
  subnet_id              = var.private_subnet_id
  vpc_security_group_ids = [aws_security_group.sonarqube.id]

  user_data = base64encode(templatefile("${path.module}/sonarqube-init.sh", {
    sonarqube_version = "10.3"
  }))

  tags = {
    Name = "sonarqube-server"
  }
}

# AMI data source
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]  # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Outputs
output "sonarqube_ip" {
  value       = aws_instance.sonarqube.private_ip
  description = "SonarQube server private IP"
}

output "sonarqube_security_group_id" {
  value       = aws_security_group.sonarqube.id
  description = "SonarQube security group ID"
}
