module "fr_cluster" {
  source             = "terraform-aws-modules/eks/aws"
  version            = "~> 21.0"
  name               = "fr-cluster"
  kubernetes_version = "1.33"

  vpc_id              = module.fr_vpc.vpc_id
  security_group_name = "fr-cluster-native-sg"
  subnet_ids          = module.fr_vpc.private_subnets

  # Endpoint access
  endpoint_private_access = true
  endpoint_public_access = true
  # Optional: Adds the current caller identity as an administrator via cluster access entry
  enable_cluster_creator_admin_permissions = true

  # Disable encryption completely
  create_kms_key           = false
  attach_encryption_policy = false
  encryption_config        = null


  addons = {
    "vpc-cni" = {
      before_compute = true
    },
    "coredns"    = {},
    "kube-proxy" = {}
  }

  eks_managed_node_groups = {
    fr_cluster_node_group = {
      name = "fr-cluster-node-group"
      # Starting on 1.30, AL2023 is the default AMI type for EKS managed node groups
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.small"]

      create_launch_template     = false
      use_custom_launch_template = false

      min_size     = 2
      max_size     = 2
      desired_size = 2

      remote_access = {
        ec2_ssh_key = "iamridoydey-aws-login"
      }

      create_iam_role        = true
      vpc_security_group_ids = [module.fr_private_sg.security_group_id]
    }
  }

  tags = {
    Environment = "dev"
  }
}



module "fr_envoy_irsa" {
  source = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
  name   = "fr-envoy-irsa"

  oidc_providers = {
    this = {
      provider_arn               = module.fr_cluster.oidc_provider_arn
      namespace_service_accounts = ["envoy-gateway-system:envoy-gateway"]
    }
  }

  tags = {
    Terraform = "true"
  }
}




module "fr_envoy_irsa_policy" {
  source = "terraform-aws-modules/iam/aws//modules/iam-policy"

  name        = "fr-envoy-policy"
  description = "IAM policy for flip route gateway IRSA"

  policy = <<-EOF
    {
      "Version": "2012-10-17",
      "Statement": [
        {
          "Action": [
            "elasticloadbalancing:*",
            "ec2:DescribeSecurityGroups",
            "ec2:DescribeInstances",
            "ec2:DescribeVpcs",
            "ec2:DescribeSubnets"
          ],
          "Effect": "Allow",
          "Resource": "*"
        }
      ]
    }
  EOF

  tags = {
    Environment = "dev"
  }
}


resource "aws_iam_role_policy_attachment" "envoy_gateway" {
  role       = module.fr_envoy_irsa.name
  policy_arn = module.fr_envoy_irsa_policy.arn
}

