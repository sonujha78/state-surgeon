locals {
  name = "state-surgeon-${var.env}"
  tags = {
    Project     = "state-surgeon"
    Environment = var.env
    ManagedBy   = "terraform"
  }
}

module "network" {
  source   = "../../modules/network"
  name     = local.name
  vpc_cidr = var.vpc_cidr
  tags     = local.tags
}

module "storage" {
  source      = "../../modules/storage"
  bucket_name = "${local.name}-data"
  tags        = local.tags
}

module "messaging" {
  source = "../../modules/messaging"
  name   = local.name
  tags   = local.tags
}

module "compute" {
  source             = "../../modules/compute"
  name               = "${local.name}-app"
  ami_id             = var.ami_id
  instance_type      = var.instance_type
  security_group_ids = [module.network.app_security_group_id]
  tags               = local.tags
}
