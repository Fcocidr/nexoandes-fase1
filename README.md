# NexoAndes - U3: monitoreo, autoescalamiento y remediación en AWS (IaC)

Infraestructura como código (Terraform) que despliega el Portal Operacional NexoAndes en AWS detrás de un ALB y un grupo de Auto Scaling, con monitoreo en CloudWatch, una política de escalamiento por CPU y remediación automática ante una instancia no sana. Los cambios se aplican solo con el pipeline de GitHub Actions y aprobación manual. Evaluación Sumativa U3 - Automatización de Infraestructura con IaC (IC106TICL).

## Identificación

| Dato | Valor |
|---|---|
| Proyecto / fase | NexoAndes / U3 |
| X | 5 (número de lista; el docente no asignó otro) |
| Alumno / curso | a005 / c01 |
| Prefijo de nombres | Recursos heredados de U2: `na-u2-c01-a005` + sufijo (`-aws-asg`, `-aws-lt`). Recursos propios de U3: `na-u3-c01-a005` + sufijo (política de escalamiento y bucket de apoyo) |
| Región | us-east-1 (laboratorio AWS Academy) |
| Alcance | Todo en AWS. En U3 no se despliega ni modifica nada en Azure |
| Versión del Portal | `portal_version = u3-v1`, `build_ref = u3-aws-1` (valores en `terraform/u3.tfvars`) |

## Diagrama de la implementación

```mermaid
flowchart TB
  subgraph GEST["Gestion por API (HTTPS 443)"]
    REPO["Repositorio GitHub: rama, PR y main"]
    PIPE["Pipeline GitHub Actions: controles, plan, aprobacion manual, apply o destroy"]
    REPO --> PIPE
  end
  CLI["Cliente y observador independiente (PowerShell y curl)"]
  subgraph AWS["AWS us-east-1 - VPC 10.5.0.0/16"]
    ALB["ALB internet-facing, HTTP 80"]
    TG["Target Group HTTP 80, salud en /health"]
    subgraph ASG["Auto Scaling Group: minimo 2, deseada 2, maximo 3, salud ELB, gracia 300 s"]
      EA["EC2 Portal m7i-flex.large, subred A 10.5.10.0/24, us-east-1a"]
      EB["EC2 Portal m7i-flex.large, subred B 10.5.20.0/24, us-east-1b"]
    end
    POL["Politica de seguimiento de objetivo: CPU promedio del grupo, objetivo 25 por ciento"]
    CW["CloudWatch: CPUUtilization con monitoreo detallado y alarmas alta y baja de la politica"]
    S3["S3 privado de coordinacion: token y eventos de los ensayos"]
  end
  PIPE -->|"crea y retira recursos"| AWS
  CLI -->|"HTTP 80 al DNS del ALB"| ALB
  ALB --> TG
  TG --> EA
  TG --> EB
  EA --> CW
  EB --> CW
  CW --> POL
  POL -->|"agrega o quita instancias"| ASG
  TG -.->|"salud ELB: reemplaza instancias no sanas"| ASG
  EA -.-> S3
  EB -.-> S3
```

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `.github/workflows/terraform.yml` | Pipeline: controles previos, plan, apply y destroy con aprobación manual (environment `aprobacion`), y verificación independiente con plan posterior |
| `terraform/` | Configuración principal (`main.tf`, `variables.tf`, `outputs.tf`, `providers.tf`, `versions.tf`, `backend.tf`), valores de U3 (`u3.tfvars`) y bloqueo de proveedores (`.terraform.lock.hcl`) |
| `terraform/modules/` | Módulos `network`, `security`, `alb`, `compute`, `monitoring` y `coordination` |
| `terraform/templates/` | Archivos de arranque del Portal (`user_data_u3.sh.tpl`) |
| `terraform/tests/` | Prueba de Terraform (`u3.tftest.hcl`) |
| `scripts/` | Observadores en PowerShell (`arrancar_u3.ps1`, `observador_u3.ps1`, `capacidad_u3.ps1`) |

## Matriz de señales

| Señal | Fuente y dimensión | Agregación y periodo | Umbral o condición | Decisión | Criticidad |
|---|---|---|---|---|---|
| Demanda: CPU del grupo | CloudWatch `AWS/EC2`, `CPUUtilization`, dimensión `AutoScalingGroupName` | Promedio, 1 min (monitoreo detallado) | Objetivo 25 %. Alarma alta sobre el objetivo; alarma baja tras unas 15 muestras bajo ~90 % del objetivo | **Acción automática:** la política `na-u3-c01-a005-aws-cpu-tt` agrega o quita instancias (mín. 2, máx. 3) | Alta: afecta capacidad y costo |
| Salud: destino del ALB | Revisión de salud del Target Group (HTTP, `/health`, espera 200) y salud del grupo tipo ELB (gracia 300 s) | Estado sano o no sano por destino | `/health` devuelve 503 (falla inyectada) | **Acción automática:** el grupo termina la instancia y lanza otra. `HealthyHostCount` queda como consulta informativa, sin alarma | Alta: afecta disponibilidad |
| Función: `/api/check` por el ALB | Observador independiente (`curl.exe` desde el computador del alumno) | Código HTTP y `functional = true`, cada 10 a 20 s | Distinto de 200 o `functional` distinto de `true` | **Informativa:** no actúa; confirma el efecto de las acciones automáticas | Media: verifica, no corrige |

Las únicas alarmas que ejecutan acciones son las dos que crea la política de seguimiento de objetivo.

## Plan previo de los ensayos

| Grupo | Datos declarados |
|---|---|
| Demanda | Métrica `CPUUtilization`, promedio, periodo de 1 min, objetivo 25 %. Capacidad inicial 2, mínima 2, máxima 3. Carga acotada: 2 procesos al 70 % durante 300 s en una instancia (≈ 70 % de esa instancia y ≈ 35 % de promedio del grupo; con un solo proceso el promedio sería ≈ 17 % y no escalaría). Calentamiento 180 s y gracia de salud 300 s |
| Falla | Recurso: la instancia que atiende el Portal, confirmada por su ID. Condición: HTTP 503 en `/health` y `/api/check`. Señal: destino no sano en el Target Group. Controlador: el grupo con revisión de salud ELB. Acción esperada: terminar la instancia y lanzar un reemplazo (5 a 8 min) |
| Aceptación | `/api/check` por el ALB con HTTP 200, `functional = true`, identidad `a005`, `c01`, `X = 5`, versión `u3-v1` y build `u3-aws-1`. Al final: 2 instancias `InService` y `Healthy` y 2 destinos sanos |
| Límites | Máximo 6 EC2 no terminadas y reserva de reemplazo de 2 (plan: 3 como máximo). Carga máxima del Portal: 300 s, 70 % y 2 procesos |
| Registro | ID de ensayo y hora UTC del Portal; observador independiente (CSV cada 10 a 20 s); historial de actividades del grupo e historial de alarmas; eventos de S3 |

## Operación

1. **Credenciales.** Las credenciales temporales del laboratorio se guardan como secretos del repositorio (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` y `AWS_SESSION_TOKEN`). Se actualizan al iniciar cada sesión del laboratorio. No hay credenciales en el código.
2. **Despliegue.** En GitHub, pestaña Actions, flujo `terraform-nexoandes-u3`: Run workflow con la acción `apply` y la etapa `completo`. El pipeline ejecuta los controles y el plan, espera la aprobación manual, aplica y termina con una verificación independiente y un plan posterior.
3. **Observadores.** Desde PowerShell: `.\scripts\arrancar_u3.ps1 -Endpoint http://DNS-DEL-ALB -Etiqueta demanda` lanza el observador de HTTP y el de capacidad. Guardan CSV con hora UTC. En los ensayos del 11 y 12 de diciembre de 2026 usé variantes locales equivalentes (`observador.ps1` y `observador_falla.ps1`), cuyos registros van en el ZIP de la entrega.
4. **Ensayo de demanda.** En el Portal: token de operador, casilla de confirmación, 300 s, 70 %, 2 procesos y Generar carga. Se observa la política (alarma alta, capacidad deseada de 2 a 3) y la reducción posterior. Se cierra con Cerrar ensayo tras verificar.
5. **Ensayo de falla.** En el Portal: Iniciar falla controlada y escribir la confirmación `FALLA` seguida del ID de la instancia. El Portal no repara nada: el grupo retira la instancia y lanza otra.
6. **Verificación.** Consultas independientes a AWS (grupo, política, alarmas, instancias, destinos) y un plan posterior con la acción `plan`, que debe terminar en `No changes`.

## Limpieza

1. Detener generadores y cerrar los ensayos (no debe existir `active.json` en S3).
2. Copiar los registros de S3 al computador **sin** `operator.json` (contiene el token): `aws s3 sync s3://<bucket-de-coordinacion>/<prefijo>/control/ <carpeta> --exclude "operator.json"`.
3. En Actions: `terraform-nexoandes-u3`, acción `destroy` y aprobación manual.
4. Comprobar con consultas independientes que no quedan grupos de Auto Scaling, plantillas, balanceadores, Target Groups, alarmas, EC2, NAT, IP elásticas ni VPC no predeterminadas.
5. No recrear recursos ya eliminados. Las credenciales del laboratorio vencen al terminar la sesión.

## Resultados

| Ensayo | Inicio (UTC) | Resultado |
|---|---|---|
| Demanda `1b62c49f-c4de-45f6-ae41-a9c91a158776` | 11-12-2026 22:51:58 | Alarma alta 22:56:19, tercera instancia sana 22:57:38; alarma baja 23:13:05 y vuelta a 2. 241 muestras sin errores |
| Falla `08052e5e-9c71-4e53-bf7f-a6b1903af6f1` | 12-12-2026 03:52:47 | Instancia afectada retirada a las 03:55:07 y reemplazo lanzado a las 03:55:08; 2 destinos sanos a las 03:56:12 |
| Plan posterior | 12-12-2026 04:21:08 | `No changes` (commit `5091db8`) |

El detalle, las capturas y las limitaciones están en la Ficha de Evidencias Técnicas U3.

## Restricciones y decisiones

- El bucket de coordinación se creó fuera de Terraform porque una política de la organización del laboratorio negaba crearlo desde el flujo (PR n.º 8).
- Cuando el laboratorio se cierra, las instancias se detienen y el grupo queda sin ellas. Se recompuso cambiando la capacidad de 0 a 2 con la línea de comandos de AWS, y el plan posterior confirmó que no hubo diferencias con el código.
- El observador toma muestras cada 10 a 20 s: no prueba lo ocurrido entre muestras.

## Declaración de uso de IA

Herramienta: Claude (Anthropic). Lo usé como asistente para planificar los pasos, preparar comandos, interpretar resultados y redactar borradores de documentos. Yo ejecuté los comandos y el pipeline, aprobé los despliegues y revisé los resultados en AWS y en GitHub.

## Referencias

- AWS. Target tracking scaling policies for Amazon EC2 Auto Scaling. https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-scaling-target-tracking.html
- AWS. About the health checks for your Auto Scaling group. https://docs.aws.amazon.com/autoscaling/ec2/userguide/health-checks-overview.html
- AWS. Health check grace period. https://docs.aws.amazon.com/autoscaling/ec2/userguide/health-check-grace-period.html
- HashiCorp. Manage AWS Auto Scaling Groups. https://developer.hashicorp.com/terraform/tutorials/aws/aws-asg
- Instituto Profesional San Sebastián (2026). Evaluación Sumativa U3, README y anexos de apoyo [Material de la asignatura].
