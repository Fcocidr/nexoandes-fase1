mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_s3_bucket" {
    defaults = {
      bucket = "na-u3-c01-a017-coord-123456789012"
    }
  }

  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }
}

variables {
  x              = 17
  course         = "c01"
  portal_version = "u3-v1"
  build_ref      = "u3-aws-1"
}

run "direccionamiento_y_nombres_u3" {
  command = plan

  assert {
    condition     = output.vpc_cidr == "10.17.0.0/16"
    error_message = "La VPC debe ser 10.X.0.0/16 con X igual al numero asignado."
  }

  assert {
    condition     = output.subnet_cidrs["a"] == "10.17.10.0/24" && output.subnet_cidrs["b"] == "10.17.20.0/24"
    error_message = "Las subredes deben ser 10.X.10.0/24 (A) y 10.X.20.0/24 (B)."
  }

  assert {
    condition     = output.name_prefix == "na-u2-c01-a017" && output.u3_prefix == "na-u3-c01-a017" && output.student == "a017"
    error_message = "Los recursos heredados conservan na-u2 y los nuevos usan na-u3-cNN-aNNN."
  }

  assert {
    condition     = output.coord_bucket == "na-u3-c01-a017-coord-123456789012" && output.coord_prefix == "na-u3-c01-a017/control"
    error_message = "El bucket y el prefijo de coordinacion deben ser exclusivos del alumno y la cuenta."
  }
}

run "capacidad_y_limite_de_seis" {
  command = plan

  assert {
    condition     = output.asg_min_size == 2 && output.asg_max_size == 3
    error_message = "La capacidad debe ser minima 2 y maxima 3."
  }

  assert {
    condition     = output.asg_max_size + var.replacement_reserve <= 6
    error_message = "Maximo del ASG mas reserva de reemplazo no debe superar seis EC2."
  }
}

run "salud_politica_y_seguridad" {
  command = plan

  assert {
    condition     = output.health_check_path == "/health"
    error_message = "La ruta de salud del Target Group debe ser /health."
  }

  assert {
    condition     = output.scaling_policy_name == "na-u3-c01-a017-aws-cpu-tt"
    error_message = "La politica de escalamiento debe usar el prefijo U3."
  }

  assert {
    condition     = module.compute.imds_http_tokens == "required"
    error_message = "Las instancias deben exigir IMDSv2 (http_tokens = required)."
  }
}

run "user_data_dentro_del_limite_ec2" {
  command = plan

  assert {
    condition     = output.user_data_encoded_bytes < 21844
    error_message = "El user data comprimido supera el maximo de 16 KiB de EC2."
  }
}

run "etapa_de_apoyos_sin_instancias" {
  command = plan

  variables {
    asg_min_size        = 0
    asg_initial_desired = 0
  }

  assert {
    condition     = output.asg_min_size == 0
    error_message = "La etapa de apoyos debe crear el ASG sin instancias."
  }
}

run "rechaza_x_invalido" {
  command = plan

  variables {
    x = 300
  }

  expect_failures = [var.x]
}

run "rechaza_maximo_que_supera_seis" {
  command = plan

  variables {
    max_capacity = 5
  }

  expect_failures = [var.max_capacity]
}

run "rechaza_origen_invalido" {
  command = plan

  variables {
    allowed_cidr = "cualquiera"
  }

  expect_failures = [var.allowed_cidr]
}
