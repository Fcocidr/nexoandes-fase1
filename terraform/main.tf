data "aws_caller_identity" "current" {}

# AMI Ubuntu 24.04 resuelta desde el parametro oficial; el ID real queda en el output ami_id.
data "aws_ssm_parameter" "ubuntu" {
  name = var.ami_ssm_parameter
}

locals {
  student = format("a%03d", var.x)

  # Recursos heredados de U2 conservan su prefijo; los recursos nuevos de U3 usan na-u3.
  name_prefix = "na-u2-${var.course}-${local.student}"
  u3_prefix   = "na-u3-${var.course}-${local.student}"
  asg_name    = "${local.name_prefix}-aws-asg"
  vpc_cidr    = "10.${var.x}.0.0/16"
  ami_id      = nonsensitive(data.aws_ssm_parameter.ubuntu.value)

  coord_bucket = "${local.u3_prefix}-coord-${data.aws_caller_identity.current.account_id}"
  coord_prefix = "${local.u3_prefix}/control"

  subnets = {
    a = { cidr = cidrsubnet(local.vpc_cidr, 8, 10), az = var.availability_zones[0] }
    b = { cidr = cidrsubnet(local.vpc_cidr, 8, 20), az = var.availability_zones[1] }
  }

  common_tags = {
    proyecto  = "NexoAndes"
    fase      = "U3"
    alumno    = local.student
    curso     = var.course
    proveedor = "aws"
  }

  # Unica entrada de la plantilla docente: JSON en Base64, sin secretos.
  portal_config = {
    student             = local.student
    course              = var.course
    x                   = var.x
    build               = var.build_ref
    app_version         = var.portal_version
    account_id          = data.aws_caller_identity.current.account_id
    aws_region          = var.aws_region
    asg_name            = local.asg_name
    target_group_arn    = module.alb.target_group_arn
    coord_bucket        = module.coordination.bucket_name
    coord_prefix        = local.coord_prefix
    instance_limit      = 6
    replacement_reserve = var.replacement_reserve
    max_load_seconds    = var.max_load_seconds
    max_cpu_percent     = var.max_cpu_percent
    max_workers         = var.max_workers
  }

  portal_user_data = templatefile("${path.module}/templates/user_data_u3.sh.tpl", {
    portal_config_b64 = base64encode(jsonencode(local.portal_config))
  })
}

module "network" {
  source = "./modules/network"

  name_prefix = local.name_prefix
  vpc_cidr    = local.vpc_cidr
  subnets     = local.subnets
  tags        = local.common_tags
}

module "security" {
  source = "./modules/security"

  name_prefix  = local.name_prefix
  vpc_id       = module.network.vpc_id
  allowed_cidr = var.allowed_cidr
  tags         = local.common_tags
}

module "alb" {
  source = "./modules/alb"

  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  subnet_ids        = module.network.subnet_ids
  security_group_id = module.security.alb_security_group_id
  tags              = local.common_tags
}

module "coordination" {
  source = "./modules/coordination"

  bucket_name = local.coord_bucket
  tags        = local.common_tags
}

module "compute" {
  source = "./modules/compute"

  name_prefix           = local.name_prefix
  asg_name              = local.asg_name
  policy_name           = "${local.u3_prefix}-aws-cpu-tt"
  ami_id                = local.ami_id
  instance_type         = var.instance_type
  instance_profile_name = var.instance_profile_name
  user_data             = local.portal_user_data
  security_group_id     = module.security.ec2_security_group_id
  subnet_ids            = module.network.subnet_ids
  target_group_arn      = module.alb.target_group_arn
  min_size              = var.asg_min_size
  initial_desired       = var.asg_initial_desired
  max_size              = var.max_capacity
  target_cpu_percent    = var.target_cpu_percent
  warmup_seconds        = var.instance_warmup_seconds
  grace_seconds         = var.health_check_grace_seconds
  detailed_monitoring   = var.detailed_monitoring
  tags                  = local.common_tags

  # La ruta a Internet y el bucket de apoyo deben existir antes de que las instancias ejecuten el bootstrap.
  depends_on = [module.network, module.coordination]
}

module "monitoring" {
  source = "./modules/monitoring"

  name_prefix        = local.u3_prefix
  region             = var.aws_region
  asg_name           = module.compute.asg_name
  alb_arn_suffix     = module.alb.arn_suffix
  tg_arn_suffix      = module.alb.target_group_arn_suffix
  target_cpu_percent = var.target_cpu_percent
  base_capacity      = 2
  tags               = local.common_tags
}
