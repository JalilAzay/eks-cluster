data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # Use the first 2 AZs in the region - EKS needs at least 2 for HA
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

# ---------------------------------------------------------------------------
# STEP 1: Networking - VPC with public + private subnets across 2 AZs
# ---------------------------------------------------------------------------
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  private_subnets = [cidrsubnet(var.vpc_cidr, 4, 0), cidrsubnet(var.vpc_cidr, 4, 1)]
  public_subnets  = [cidrsubnet(var.vpc_cidr, 4, 2), cidrsubnet(var.vpc_cidr, 4, 3)]

  enable_nat_gateway   = true
  single_nat_gateway   = true # cost-saver for a practice cluster; use one-per-AZ in real prod
  enable_dns_hostnames = true

  # Required tags so the EKS/AWS load balancer controller can auto-discover subnets
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# ---------------------------------------------------------------------------
# STEP 2 (IAM) + STEP 3 (control plane) + STEP 4 (node group) + STEP 5 (access)
# The community module handles all of these together - it creates the cluster
# IAM role, node IAM role, control plane, managed node group, and access entries.
# ---------------------------------------------------------------------------
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.cluster_name
  kubernetes_version = var.cluster_version

  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.private_subnets # worker nodes live in private subnets
  control_plane_subnet_ids = module.vpc.private_subnets

  endpoint_public_access = true # simplifies first-time kubectl access; lock this down later

  eks_managed_node_groups = {
    default = {
      instance_types = [var.node_instance_type]
      min_size       = var.node_min_size
      max_size       = var.node_max_size
      desired_size   = var.node_desired_size
    }
  }

  # Grants the IAM identity running `terraform apply` cluster-admin access
  # via an EKS access entry (modern replacement for the old aws-auth ConfigMap).
  enable_cluster_creator_admin_permissions = true
}