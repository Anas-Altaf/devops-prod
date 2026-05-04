# Assignment 4: CI/CD Pipelines with Jenkins and Groovy

## Overview
This repository contains a complete CI/CD pipeline implementation using Jenkins, Groovy, Docker, and AWS infrastructure.

## Prerequisites
- AWS Account with appropriate IAM permissions
- Git and GitHub account
- SSH key pair for EC2 instances
- Terraform 1.x
- Docker installed locally for testing

## Repository Structure
```
assignment-4/
├── app/                    # Sample application code
├── jenkins/                # Jenkins controller and agent Terraform
│   ├── controller.tf
│   ├── agent.tf
│   ├── setup.md           # Setup documentation
│   └── plugins.txt        # Installed Jenkins plugins
├── pipelines/             # Jenkinsfiles for various pipelines
│   ├── Jenkinsfile        # Main application pipeline
│   └── infra-pipeline     # Terraform CI/CD pipeline
├── terraform/             # AWS infrastructure (Assignment 3 + Blue-Green)
│   ├── vpc.tf
│   ├── security-groups.tf
│   ├── auto-scaling.tf
│   ├── load-balancer.tf
│   ├── ecr.tf
│   └── backend.tf
├── observability/         # Prometheus, Grafana, and monitoring
│   ├── docker-compose.yml
│   ├── prometheus.yml
│   └── grafana-dashboard.json
└── README.md             # This file
```

## Team Contributions
| Team Member | Tasks | Contribution |
|-------------|-------|--------------|
| Member 1    | Tasks 1, 4 | Jenkins setup, SonarQube integration |
| Member 2    | Tasks 2, 3, 5, 6, 7 | Pipelines, shared library, deployments |

## Quick Start

### 1. Set Up Jenkins Infrastructure (Task 1)
```bash
cd assignment-4/jenkins
terraform init
terraform plan
terraform apply
```

### 2. Configure Jenkins UI
- Access Jenkins at `http://<controller-ip>:8080`
- Complete initial setup wizard
- Install required plugins
- Create credentials for AWS, GitHub, SonarQube, Docker, Slack
- Register build agent

### 3. Deploy SonarQube (Task 4)
Handled via terraform in jenkins/ directory. Configuration documented in setup.md.

### 4. Set Up Application Pipeline (Task 2)
Push the application code to `main` or feature branches. Jenkins will automatically trigger builds via webhook.

### 5. Deploy Infrastructure and Application (Task 7)
```bash
cd assignment-4/terraform
terraform init -backend-config="key=assignment-4/terraform.tfstate"
terraform apply
```

## Pipeline Execution

### Main Application Pipeline
Triggered automatically on push to any branch or PR.

### Infrastructure Pipeline (infra-pipeline)
Manual trigger with parameters:
- ACTION: plan / apply / destroy
- AUTO_APPROVE: true / false

### Manual Rollback Job
Manually flips Blue-Green traffic back to previous color.

## Key Features Implemented

✓ Task 1: Jenkins Controller + Agent on separate EC2 instances
✓ Task 2: Declarative pipeline with parallel testing and notifications
✓ Task 3: Reusable Groovy shared library (jenkins-shared-library repo)
✓ Task 4: SonarQube integration with Quality Gates
✓ Task 5: Multi-stage Docker build and Trivy vulnerability scanning
✓ Task 6: Terraform-driven infrastructure updates from Jenkins
✓ Task 7: Blue-Green deployment with smoke tests and rollback

## Monitoring and Observability

Access Prometheus and Grafana dashboards:
- Prometheus: `http://<jenkins-ip>:9090`
- Grafana: `http://<jenkins-ip>:3000`

See `observability/runbook.md` for details.

## Cleanup

To tear down all infrastructure:
```bash
cd assignment-4/terraform
terraform destroy

cd assignment-4/jenkins
terraform destroy
```

## Shared Library Repository
The Groovy shared library is maintained in a separate repository: `jenkins-shared-library`
See Task 3 documentation for details.

## References
- [Jenkins Declarative Pipeline](https://www.jenkins.io/doc/book/pipeline/declarative-intro/)
- [SonarQube](https://www.sonarqube.org/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Blue-Green Deployment Pattern](https://martinfowler.com/bliki/BlueGreenDeployment.html)

---
**Assignment 4 - DevOps Course**  
Due: [DATE]  
Submission Format: PDF Report + ZIP Archive
