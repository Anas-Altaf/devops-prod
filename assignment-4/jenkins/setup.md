# Jenkins Controller and Agent Setup

## Overview
This document describes the setup of the Jenkins CI/CD infrastructure on AWS, including the controller node and a distributed build agent.

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                     VPC (Assignment 3)               │
├─────────────────────────────────────────────────────┤
│                                                      │
│  ┌──────────────────┐       ┌──────────────────┐   │
│  │  Public Subnet   │       │ Private Subnet   │   │
│  │                  │       │                  │   │
│  │  Jenkins         │       │  Build Agent     │   │
│  │  Controller      │       │  (linux-agent)   │   │
│  │  :8080           │       │                  │   │
│  │                  │       │  SSH port 22     │   │
│  │  IP: 10.0.1.x    │       │  IP: 10.0.2.x    │   │
│  └──────────────────┘       └──────────────────┘   │
│          │                           │              │
│          └───────SSH connection──────┘              │
│                                                      │
└─────────────────────────────────────────────────────┘
```

## Task Breakdown

### Controller EC2 Instance

**Instance Details:**
- **Instance Type:** t3.medium or larger
- **AMI:** Ubuntu 22.04 LTS
- **Subnet:** Public subnet (from Assignment 3)
- **Security Group:** Inbound rules:
  - Port 8080 from your IP only (HTTP for Jenkins UI)
  - Port 22 from your IP only (SSH for administration)
  - Port 50000 from private subnet (Agent communication)
  - Port 9000 to SonarQube agent SG (for code quality)
- **IAM Role:** `jenkins-controller-role` with permissions:
  - ECR full access (for pushing/pulling images)
  - EC2 describe and tag instances
  - S3 for artifact storage and terraform state
  - IAM read-only (for agent role assumption)

**User Data Script Installs:**
- Java 17 (OpenJDK)
- Git
- Docker
- AWS CLI v2
- Terraform 1.x
- Jenkins LTS

**User Data Script Content:**
```bash
#!/bin/bash
set -e

# Update system
apt-get update
apt-get upgrade -y

# Install Java 17
apt-get install -y openjdk-17-jdk-headless
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

# Install Git
apt-get install -y git

# Install Docker
apt-get install -y docker.io
usermod -aG docker ubuntu
systemctl enable docker
systemctl start docker

# Install AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
apt-get install -y unzip
unzip awscliv2.zip
./aws/install

# Install Terraform
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
mv terraform /usr/local/bin/

# Install Jenkins LTS
wget -q -O - https://pkg.jenkins.io/debian-stable/jenkins.io.key | apt-key add -
sh -c 'echo deb https://pkg.jenkins.io/debian-stable binary/ > /etc/apt/sources.list.d/jenkins.list'
apt-get update
apt-get install -y jenkins

# Start Jenkins
systemctl enable jenkins
systemctl start jenkins

# Output initial admin password (retrieve from EC2 Systems Manager Parameter Store or logs)
echo "Jenkins initial password:" $(cat /var/lib/jenkins/secrets/initialAdminPassword)
```

### Agent EC2 Instance

**Instance Details:**
- **Instance Type:** t3.medium
- **AMI:** Ubuntu 22.04 LTS
- **Subnet:** Private subnet (from Assignment 3)
- **Security Group:** Inbound rules:
  - Port 22 from Jenkins controller SG only
  - Port 443 to any (for outbound HTTPS)
- **IAM Role:** `jenkins-agent-role` with permissions:
  - ECR push/pull
  - EC2 describe (for Blue-Green deployment queries)
  - S3 read/write (for artifacts and terraform state)
  - CloudWatch logs (for monitoring)
- **Label:** `linux-agent`

**User Data Script Installs:**
- Java 17
- Docker
- AWS CLI v2
- Git
- SSH server (pre-installed on Ubuntu)

**SSH Agent Setup:**
1. Generate SSH key pair on controller: `ssh-keygen -t rsa -N "" -f jenkins_agent_key`
2. Copy public key to agent's `~/.ssh/authorized_keys`
3. Add private key as Jenkins credential (SSH username with private key)
4. In Jenkins > Manage Nodes > New Node:
   - **Name:** linux-agent
   - **Type:** Permanent Agent
   - **Launch method:** SSH
   - **Host:** [agent private IP]
   - **Credentials:** Select the SSH key credential
   - **Labels:** linux-agent
   - **Usage:** Only build jobs with label expression matching this node

## Initial Jenkins Configuration

### Step 1: Unlock Jenkins
1. SSH to controller: `ssh -i your-key.pem ubuntu@<controller-ip>`
2. Get initial password: `sudo cat /var/lib/jenkins/secrets/initialAdminPassword`
3. Visit `http://<controller-ip>:8080` and enter the password

### Step 2: Complete Setup Wizard
- **Create First Admin User:** Set username and password (do NOT keep default)
- **Install Suggested Plugins:** Accept

### Step 3: Install Required Plugins
Go to **Manage Jenkins > Manage Plugins > Available** and install:
- Pipeline (workflow-aggregator)
- GitHub Branch Source (github-branch-source)
- Docker Pipeline (docker-workflow)
- Credentials Binding (credentials-binding)
- Pipeline Utility Steps (pipeline-utility-steps)
- SonarQube Scanner (sonarqube)
- Blue Ocean (blueocean)
- Git (git)
- Slack Notification (slack)
- Email Extension Plugin (email-ext)

### Step 4: Create Global Credentials
Go to **Manage Jenkins > Manage Credentials > System > Global credentials**

Create the following credentials:
1. **AWS Credentials**
   - Kind: AWS Credentials
   - ID: `aws-credentials`
   - Access Key ID: [your-access-key]
   - Secret Access Key: [your-secret-key]

2. **GitHub Personal Access Token**
   - Kind: Secret text
   - ID: `github-pat`
   - Secret: [your-PAT]

3. **Docker/ECR Credentials**
   - Kind: Username with password
   - ID: `ecr-credentials`
   - Username: AWS
   - Password: [base64-encoded docker config or ECR login token]

4. **SonarQube Token**
   - Kind: Secret text
   - ID: `sonarqube-token`
   - Secret: [token-generated-in-sonarqube]

5. **Slack Webhook**
   - Kind: Secret text
   - ID: `slack-webhook`
   - Secret: [your-slack-webhook-url]

### Step 5: Configure GitHub Plugin
Go to **Manage Jenkins > System > GitHub**
- **API URL:** https://api.github.com
- **Credentials:** Select your GitHub PAT credential

### Step 6: Register SonarQube Server
Go to **Manage Jenkins > System > SonarQube servers**
- **Name:** SonarQube
- **Server URL:** http://[sonarqube-ip]:9000
- **Server authentication token:** Select your SonarQube token credential

### Step 7: Configure Agent
See section below.

## Configuring the Build Agent

### On the Controller (Jenkins UI)

1. Go to **Manage Jenkins > Manage Nodes and Clouds**
2. Click **New Node**
3. **Node name:** linux-agent
4. **Type:** Permanent Agent
5. **Launch method:** Launch agents via SSH
6. **Host:** [agent-private-ip]
7. **Credentials:** SSH username with private key (created below)
8. **Labels:** linux-agent
9. **Usage:** Only build jobs with label expression matching this node
10. **Java executable:** /usr/bin/java17
11. **Prefix Start Agent Command:** 
12. **Suffix Start Agent Command:**

### Generate SSH Key for Agent Communication

On the Jenkins controller EC2 instance:
```bash
sudo su - jenkins
ssh-keygen -t rsa -b 4096 -f ~/.ssh/jenkins_agent_key -N ""
cat ~/.ssh/jenkins_agent_key.pub
```

Copy the public key to the agent's `/home/ubuntu/.ssh/authorized_keys`.

Then in Jenkins:
1. Go to **Manage Jenkins > Manage Credentials > System > Global credentials**
2. **Add Credentials**
3. **Kind:** SSH Username with private key
4. **Username:** ubuntu
5. **Private Key:** Paste the content of `~/.ssh/jenkins_agent_key` (on controller)
6. **ID:** `jenkins-agent-ssh`
7. **Passphrase:** (leave empty if no passphrase was set)

## Verification Checklist

- [ ] Jenkins UI accessible at `http://<controller-ip>:8080`
- [ ] Admin user created and logged in
- [ ] All required plugins installed (verify in Manage Plugins)
- [ ] All credentials created and masked in Manage Credentials
- [ ] Agent shows "online" in Manage Nodes page
- [ ] Test build runs on agent using `agent { label 'linux-agent' }`
- [ ] GitHub webhook configured and triggering builds
- [ ] Docker accessible on agent (test with `docker ps`)

## Terraform Code

### controller.tf
```hcl
# EC2 instance for Jenkins controller
# - t3.medium instance type
# - Public subnet placement
# - Security group allowing 8080, 22, 50000
# - IAM role for ECR, S3, EC2 access
# - User data script to install Java, Git, Docker, AWS CLI, Terraform, Jenkins LTS
```

### agent.tf
```hcl
# EC2 instance for Jenkins agent
# - t3.medium instance type
# - Private subnet placement
# - Security group allowing SSH from controller SG only
# - IAM role for ECR, S3, EC2, CloudWatch access
# - User data script to install Java, Docker, Git, AWS CLI
```

## Troubleshooting

### Jenkins won't start
```bash
sudo systemctl status jenkins
sudo tail -f /var/log/jenkins/jenkins.log
```

### Agent won't connect
```bash
# On controller
sudo tail -f /var/log/jenkins/jenkins.log

# On agent
sudo systemctl status ssh
sudo tail -f /var/log/auth.log
```

### Docker permission denied
```bash
sudo usermod -aG docker jenkins
sudo usermod -aG docker ubuntu
sudo systemctl restart jenkins
```

### Terraform AWS credentials not found
Ensure the Jenkins agent IAM role is attached to the EC2 instance and has proper permissions.

---
*Setup completed on: [DATE]*  
*Jenkins version: LTS*  
*Controller: [controller-ip]*  
*Agent: [agent-ip]*
