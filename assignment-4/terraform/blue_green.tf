# Blue-Green Deployment Infrastructure
# Two ASGs (blue/green) behind same ALB with switchable target groups

# Application Security Group
resource "aws_security_group" "app" {
  name_prefix = "app-"
  description = "Security group for application instances"
  vpc_id      = data.aws_vpc.main.id

  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # From within VPC
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "app-sg"
  }
}

# IAM Role for App Instances
resource "aws_iam_role" "app" {
  name_prefix = "app-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

# IAM Policy for ECR and CloudWatch
resource "aws_iam_role_policy" "app" {
  role = aws_iam_role.app.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  role = aws_iam_role.app.name
}

# User data for app instances
locals {
  app_user_data = base64encode(templatefile("${path.module}/app-init.sh", {
    ecr_repo_url = aws_ecr_repository.app.repository_url
    image_tag    = var.app_image_tag != null ? var.app_image_tag : "latest"
  }))
}

# Launch Template for Blue ASG
resource "aws_launch_template" "blue" {
  name_prefix   = "lt-blue-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type

  iam_instance_profile {
    name = aws_iam_instance_profile.app.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.app.id]
  }

  user_data = local.app_user_data

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name  = "app-blue"
      Color = "blue"
    }
  }
}

# Launch Template for Green ASG
resource "aws_launch_template" "green" {
  name_prefix   = "lt-green-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type

  iam_instance_profile {
    name = aws_iam_instance_profile.app.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.app.id]
  }

  user_data = local.app_user_data

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name  = "app-green"
      Color = "green"
    }
  }
}

# Load Balancer
resource "aws_lb" "main" {
  name_prefix = "assn4"
  internal    = false
  load_balancer_type = "application"
  subnets     = data.aws_subnets.public.ids

  tags = {
    Name = "app-alb"
  }
}

# Target Group - Blue
resource "aws_lb_target_group" "blue" {
  name_prefix = "blue-"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = data.aws_vpc.main.id

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 10
    path                = var.health_check_path
    matcher             = "200"
  }

  tags = {
    Name  = "tg-blue"
    Color = "blue"
  }
}

# Target Group - Green
resource "aws_lb_target_group" "green" {
  name_prefix = "green-"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = data.aws_vpc.main.id

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 10
    path                = var.health_check_path
    matcher             = "200"
  }

  tags = {
    Name  = "tg-green"
    Color = "green"
  }
}

# Primary Listener (Port 80) - starts with blue as default
resource "aws_lb_listener" "main" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn
  }

  lifecycle {
    ignore_changes = [default_action]  # Pipeline manages this
  }
}

# Smoke Test Listener (Port 8080) - allows testing idle color
resource "aws_lb_listener" "smoke" {
  load_balancer_arn = aws_lb.main.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn
  }

  lifecycle {
    ignore_changes = [default_action]  # Pipeline manages this
  }
}

# Auto Scaling Group - Blue (initially active)
resource "aws_autoscaling_group" "blue" {
  name                = "asg-blue"
  vpc_zone_identifier = data.aws_subnets.private.ids
  target_group_arns   = [aws_lb_target_group.blue.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  launch_template {
    id      = aws_launch_template.blue.id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
      instance_warmup        = 300
    }
  }

  tag {
    key                 = "Name"
    value               = "app-blue-asg"
    propagate_at_launch = false
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Auto Scaling Group - Green (initially idle)
resource "aws_autoscaling_group" "green" {
  name                = "asg-green"
  vpc_zone_identifier = data.aws_subnets.private.ids
  target_group_arns   = [aws_lb_target_group.green.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = 0  # Start at 0 - idle by default
  max_size         = var.max_size
  desired_capacity = 0

  launch_template {
    id      = aws_launch_template.green.id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
      instance_warmup        = 300
    }
  }

  tag {
    key                 = "Name"
    value               = "app-green-asg"
    propagate_at_launch = false
  }

  lifecycle {
    create_before_destroy = true
  }
}

# S3 Bucket for Deployment Logs
resource "aws_s3_bucket" "deploy_logs" {
  bucket = "assn4-deploy-log-${random_id.suffix.hex}"

  tags = {
    Name = "deployment-logs"
  }
}

resource "random_id" "suffix" {
  byte_length = 4
}

resource "aws_s3_bucket_versioning" "deploy_logs" {
  bucket = aws_s3_bucket.deploy_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Data source for Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Additional variables
variable "app_image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = null
}
