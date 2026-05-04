#!/bin/bash
# User data script for application EC2 instances

set -e

# Update system
apt-get update
apt-get upgrade -y

# Install Docker
apt-get install -y docker.io
usermod -aG docker ubuntu
systemctl enable docker
systemctl start docker

# Install AWS CLI
apt-get install -y awscli

# Pull and run application Docker image
ECR_URL="${ecr_repo_url}"
IMAGE_TAG="${image_tag}"

# Wait for Docker daemon to be ready
sleep 5

# Login to ECR
aws ecr get-login-password --region $(curl -s http://169.254.169.254/latest/meta-data/placement/region) | \
  docker login --username AWS --password-stdin "$ECR_URL"

# Pull and run application
docker run -d \
  --name app \
  --restart always \
  -p 3000:3000 \
  -e NODE_ENV=production \
  -e GIT_SHA=$(ec2-metadata --instance-id) \
  "$ECR_URL:$IMAGE_TAG"

# Check if container started successfully
sleep 3
docker ps | grep app || exit 1

echo "Application container started successfully"
