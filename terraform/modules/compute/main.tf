resource "aws_launch_template" "portal" {
  name          = "${var.name_prefix}-aws-lt"
  image_id      = var.ami_id
  instance_type = var.instance_type

  # El archivo supera 16 KiB sin comprimir: se envia comprimido (cloud-init lo descomprime).
  user_data = base64gzip(var.user_data)

  vpc_security_group_ids = [var.security_group_id]

  iam_instance_profile {
    name = var.instance_profile_name
  }

  monitoring {
    enabled = var.detailed_monitoring
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_type           = "gp3"
      volume_size           = 8
      encrypted             = true
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-aws-ec2" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-aws-ebs" })
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-aws-lt" })
}

resource "aws_autoscaling_group" "portal" {
  name                      = var.asg_name
  min_size                  = var.min_size
  desired_capacity          = var.initial_desired
  max_size                  = var.max_size
  vpc_zone_identifier       = var.subnet_ids
  target_group_arns         = [var.target_group_arn]
  health_check_type         = "ELB"
  health_check_grace_period = var.grace_seconds

  # Metricas del grupo a 1 minuto para el panel (capacidad deseada y en servicio).
  metrics_granularity = "1Minute"
  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupTotalInstances",
  ]

  launch_template {
    id      = aws_launch_template.portal.id
    version = aws_launch_template.portal.latest_version
  }

  dynamic "tag" {
    for_each = merge(var.tags, { Name = "${var.name_prefix}-aws-asg" })

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = false
    }
  }

  # La capacidad deseada la modifica la politica de escalamiento; Terraform no debe deshacerla.
  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

resource "aws_autoscaling_policy" "cpu_target" {
  name                      = var.policy_name
  autoscaling_group_name    = aws_autoscaling_group.portal.name
  policy_type               = "TargetTrackingScaling"
  estimated_instance_warmup = var.warmup_seconds

  target_tracking_configuration {
    target_value     = var.target_cpu_percent
    disable_scale_in = false

    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
  }
}
