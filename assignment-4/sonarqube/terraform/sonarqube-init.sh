#!/bin/bash
set -e

# Update system
apt-get update
apt-get upgrade -y

# Install Docker
apt-get install -y docker.io docker-compose
usermod -aG docker ubuntu
systemctl enable docker
systemctl start docker

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Create SonarQube directory
mkdir -p /opt/sonarqube
cd /opt/sonarqube

# Create docker-compose.yml (from parent module)
# This would typically be templated or provided by Terraform
cat > docker-compose.yml << 'EOFCOMPOSE'
version: '3.8'
services:
  sonarqube:
    image: sonarqube:${sonarqube_version}-community
    environment:
      SONAR_JDBC_URL: jdbc:postgresql://postgres:5432/sonarqube
      SONAR_JDBC_USERNAME: sonar
      SONAR_JDBC_PASSWORD: sonar123
    ports:
      - "9000:9000"
    volumes:
      - sonar_data:/opt/sonarqube/data
      - sonar_extensions:/opt/sonarqube/extensions
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_DB: sonarqube
      POSTGRES_USER: sonar
      POSTGRES_PASSWORD: sonar123
    volumes:
      - postgres_data:/var/lib/postgresql/data
volumes:
  sonar_data:
  sonar_extensions:
  postgres_data:
EOFCOMPOSE

# Start SonarQube
docker-compose up -d

echo "SonarQube is starting... (may take 2-3 minutes)"
