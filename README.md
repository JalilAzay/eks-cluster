# EKS Practice Cluster

Terraform config provisioning an EKS cluster (VPC, control plane, managed node group)
using the terraform-aws-modules registry modules. Built to get hands-on with EKS
cluster lifecycle — node scaling, draining, IRSA — before a cloud engineering interview.

## Structure
- `providers.tf` — Terraform + AWS provider config
- `variables.tf` — input variable definitions
- `terraform.tfvars` — actual values for this deployment
- `main.tf` — VPC + EKS module calls
- `outputs.tf` — cluster endpoint and kubectl config command

## Usage
terraform init
terraform plan -out=tfplan
terraform apply tfplan

aws eks update-kubeconfig --region eu-central-1 --name practice-eks
kubectl get nodes