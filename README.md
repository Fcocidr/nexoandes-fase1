# NexoAndes - Portal Operacional en AWS (IaC): U1 a U3 y Examen Transversal

Terraform modular que despliega el Portal NexoAndes en AWS (ALB + Auto Scaling Group) con monitoreo en CloudWatch, politica de escalamiento por CPU y remediacion por salud ELB. Asignatura Automatizacion de Infraestructura con IaC (IC106TICL).

## Identificacion

| Dato | Valor |
|---|---|
| X / alumno / curso | 5 / a005 / c01 |
| Region | us-east-1 (AWS Academy Learner Lab) |
| Prefijos | heredados `na-u2-c01-a005` (red, ALB, ASG, plantilla); propios de U3 `na-u3-c01-a005` (politica, alarmas, panel, bucket de coordinacion) |
| Etiquetas | proyecto=NexoAndes, fase=U3, alumno=a005, curso=c01, proveedor=aws |
| Portal | paquete ET 1.0.0 (`user_data_et.sh.tpl`), `portal_version` y `build_ref` definidos en `terraform/u3.tfvars` |

## Arquitectura

```mermaid
flowchart TB
  subgraph GEST["Gestion"]
    REPO["GitHub: rama + PR + main"] --> PIPE["Pipeline: controles, plan, aprobacion, apply / destroy"]
    STATE[("State en S3")]
    COORD[("Bucket de coordinacion de ensayos<br/>(distinto del backend)")]
  end
  PIPE -.-> STATE
  CLI["Cliente / observador"] -->|"HTTP 80"| ALB
  subgraph VPC["VPC 10.5.0.0/16 - us-east-1"]
    ALB["ALB internet-facing"] --> TG["Target Group<br/>health check del Portal"]
    subgraph ASG["ASG min 2 / max 3 - salud ELB, gracia 300 s"]
      EA["EC2 m7i-flex.large<br/>subred A 10.5.10.0/24"]
      EB["EC2 m7i-flex.large<br/>subred B 10.5.20.0/24"]
    end
    TG --> EA
    TG --> EB
  end
  CW["CloudWatch: CPU del grupo, capacidad, destinos, panel"] -.-> ASG
  POL["Politica target tracking: CPU media del grupo"] -.-> ASG
  EA -.-> COORD
  EB -.-> COORD
```

Azure: por indicacion del docente en clase (jueves 17-12-2026), todo el trabajo se realiza en AWS. Este repositorio solo contiene modulos AWS y no se agrego ni se modifico nada de Azure; las equivalencias AWS/Azure de U2 son conceptuales (ver README historico de U2).

## Estructura

```text
.
|-- .github/workflows/terraform.yml   Pipeline (plan / apply / destroy; etapas apoyos y completo)
|-- scripts/                          Observadores, reemplazo, resumenes y limpieza (ex_*.ps1)
`-- terraform/
    |-- main.tf / variables.tf / outputs.tf / providers.tf / versions.tf / backend.tf
    |-- u3.tfvars                     Identidad, version, build y objetivo (sin secretos)
    |-- templates/                    user_data_et.sh.tpl (vigente); user_data_u2/u3 (historicos)
    `-- modules/  network | security | alb | compute | coordination | monitoring
```

## Modulos

- `network`: VPC `10.X.0.0/16` y dos subredes en zonas distintas. `security`: SG del ALB y de las EC2.
- `alb`: ALB, Target Group y listener HTTP 80.
- `compute`: Launch Template (Ubuntu 24.04 por parametro SSM, `m7i-flex.large`, IMDSv2, EBS gp3 cifrado, `user_data` comprimido con el paquete ET) y ASG con salud tipo ELB; politica de target tracking sobre `ASGAverageCPUUtilization` (`target_cpu_percent`, calentamiento 180 s). El ASG usa la ultima version de la plantilla y `desired_capacity` esta en `ignore_changes` porque la administra el escalamiento.
- `coordination`: referencia al bucket de coordinacion de los ensayos (creado por CLI por una restriccion de la organizacion del laboratorio sobre su creacion desde Terraform).
- `monitoring`: tres alarmas informativas (sin acciones) y un panel con CPU del grupo, capacidad, destinos y alarmas.

## Actualizacion por reemplazo (estrategia)

Cambiar `portal_version` / `build_ref` modifica el `user_data`, crea una version nueva de la plantilla y el ASG pasa a usarla, **pero no reemplaza las instancias existentes**: el ASG no define `instance_refresh` porque el laboratorio bloquea `autoscaling:StartInstanceRefresh` (AccessDenied registrado en U2 y U3). El reemplazo lo ejecuta un unico controlador, `scripts/ex_surge.ps1`: sube la capacidad a 3, espera 3 destinos sanos, retira una instancia con la version anterior con decremento de capacidad, y repite. Asi siempre hay al menos 2 destinos saludables y el endpoint (DNS del ALB) no cambia. La version anterior de la plantilla queda disponible como retorno.

## Pipeline

Controles (`fmt -check`, `validate`, `terraform test`, TFLint, Trivy) -> plan guardado -> aprobacion manual (environment `aprobacion`) -> apply del plan aprobado -> verificacion y plan posterior. El destroy tambien exige aprobacion. Los secretos AWS_* de GitHub se renuevan en cada sesion del laboratorio.

## Operacion y verificacion

- Observador HTTP independiente (`ex_http.ps1`), capacidad y CPU (`ex_capacidad.ps1`), resumenes de demanda y falla, y comprobacion de limpieza (`ex_*.ps1`). Todas las horas se registran en UTC.
- Los botones del Portal solo provocan condiciones locales (carga o falla); el escalamiento y el reemplazo los ejecutan la politica y el ASG.

## State, autenticacion y secretos

State remoto en S3 privado (ver `backend.tf`), nunca en Git. Credenciales temporales del laboratorio como secretos de GitHub. El token del Portal vive solo en el bucket de coordinacion y en la maquina del operador, no en el repositorio ni en las evidencias.

## Examen Transversal - cambio aplicado

| Dato | Valor |
|---|---|
| Commit de partida (tag base-et) | 7771685 |
| Rama y PR del cambio | feat/examen-et, PR #13 (merge ce3899a) |
| Version y build | et / et-1, objetivo CPU 40 % |
| Run de aplicacion | n. 41 (ID 50932860821) |
| Version anterior | plantilla v1 (base / base-1) |
| Run de destroy | n. 43 |

```mermaid
flowchart LR
  PR["PR #13: u3.tfvars"] --> P["Pipeline: controles, plan, aprobacion, apply"]
  P --> LT["Plantilla v1 a v2"]
  P --> POL["Politica CPU 25 a 40 %"]
  LT --> S["ex_surge.ps1: 2 a 3, retira antiguas, vuelve a 2"]
  S --> ASG["ASG 2/2/3 con version et"]
  POL --> ASG
```
## Limitaciones conocidas

Reinicios del laboratorio dejan el ASG en 0 instancias (se recompone y se registra); un SCP niega `s3:GetBucketObjectLockConfiguration` y `autoscaling:StartInstanceRefresh`; el generador de carga del Portal actua en una sola instancia (hasta 2 procesos al 90 % por 600 s), por lo que aporta cerca de 45 % al promedio de un grupo de 2 y deja poco margen sobre el objetivo de 40 %.

## Referencias

Amazon Web Services. (s. f.). *Target tracking scaling policies for Amazon EC2 Auto Scaling*. https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-scaling-target-tracking.html

HashiCorp. (s. f.). *Manage AWS Auto Scaling Groups*. https://developer.hashicorp.com/terraform/tutorials/aws/aws-asg

Instituto Profesional San Sebastian. (2026). *Examen Transversal Final: Automatizacion de Infraestructura con IaC (IC106TICL)* [Material de la asignatura].

## Declaracion de uso de IA

Herramienta: Claude (Anthropic). Proposito: apoyo en la planificacion, en la preparacion de scripts de PowerShell y en la redaccion de documentos. La ejecucion en AWS y GitHub, las decisiones, las capturas y la verificacion de resultados son propias.
