module "dns" {
  source = "./modules/aws-dns"
}

module "vpc_frankfurt" {
  source = "./modules/aws-network"
}

module "app_cluster" {
  source          = "./modules/aws-eks"
  cluster_name    = "Main"
  hosted_zone_arn = module.dns.zone_arn
  depends_on = [
    module.vpc_frankfurt
  ]
}

module "bastion" {
  source = "./modules/aws-bastion"
  depends_on = [
    module.vpc_frankfurt,
    module.app_cluster
  ]
}

module "crate_db" {
  source            = "./modules/aws-rds"
  vpc_id            = module.vpc_frankfurt.vpc_id
  public_subnet_ids = module.vpc_frankfurt.public_subnet_ids
  my_ip_cidr        = "94.139.28.187/32"
  db_identifier     = "crate"
}