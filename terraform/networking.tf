module "fr_vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name = "fr-vpc"
  region = "us-east-1"
  cidr = "10.0.0.0/16"
  default_security_group_ingress = []
  default_security_group_egress = []

  azs             = ["us-east-1a", "us-east-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_names = ["private-subnet-1a", "private-subnet-1b"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]
  public_subnet_names = ["public-subnet-1a", "public-subnet-1b"]
  create_database_subnet_group = false
  create_elasticache_subnet_group = false
  create_redshift_subnet_group = false


  create_igw                       = true
  enable_nat_gateway               = true
  single_nat_gateway               = true
  create_private_nat_gateway_route = true

  tags = {
    Environment = "dev"
  }
}


module "fr_public_sg" {
  source = "terraform-aws-modules/security-group/aws"

  name        = "fr-public-sg"
  description = "Security group with SSH, HTTP, HTTPS and outbound access"
  vpc_id      = module.fr_vpc.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "Allow SSH"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "Allow HTTP"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      description = "Allow HTTPS"
      cidr_blocks = "0.0.0.0/0"
    },
  ]

  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      description = "Allow All Outbound"
      cidr_blocks = "0.0.0.0/0"
    }
  ]
}


# Security group rules
module "fr_private_sg" {
  source = "terraform-aws-modules/security-group/aws"

  name        = "fr-private-sg"
  description = "Security group with SSH and outbound access"
  vpc_id      = module.fr_vpc.vpc_id
  

  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "Allow SSH"
      cidr_blocks = "10.0.0.0/16" # Restrict to vpc cidr only
    },
  ]

  egress_with_cidr_blocks = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      description = "Allow All Outbound"
      cidr_blocks = "0.0.0.0/0"
    }
  ]
}

