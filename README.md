# Acortador de URLs en Google Cloud — Infraestructura como código

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=flat&logo=terraform&logoColor=white)
![Google Cloud](https://img.shields.io/badge/Google%20Cloud-4285F4?style=flat&logo=googlecloud&logoColor=white)
![Cloud Run](https://img.shields.io/badge/Cloud%20Run-4285F4?style=flat&logo=googlecloud&logoColor=white)
![Cloud SQL](https://img.shields.io/badge/Cloud%20SQL%20PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?style=flat&logo=githubactions&logoColor=white)
![Python](https://img.shields.io/badge/Python%203.11-3776AB?style=flat&logo=python&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat)

Despliegue en producción de un acortador de URLs sobre **Google Cloud**, descrito **por completo con Terraform**: Cloud Run para frontend y backend, Cloud SQL (PostgreSQL) como base de datos, gestión de secretos con Secret Manager y un pipeline de CI en GitHub Actions. Proyecto del curso Servicios en la Nube (Universidad Nacional de Colombia, sede Medellín, 2026-2).

El código de la aplicación (FastAPI) venía dado por el curso. **El trabajo de este repositorio es todo lo que rodea a la aplicación para llevarla a producción**: la arquitectura en la nube, la infraestructura como código, la gestión de secretos, la seguridad de dependencias y la automatización. El enunciado original está en [`INSTRUCCIONES.md`](./INSTRUCCIONES.md).

## Qué construí

**Infraestructura como código de extremo a extremo** — Toda la plataforma vive en `terraform/`: habilitación de APIs, red, base de datos, servicios, permisos y acceso del evaluador. El único paso manual es crear el proyecto y el bucket de *state*; lo demás se levanta y se destruye con `terraform apply` / `terraform destroy`.

**Dos servicios serverless en Cloud Run** — Frontend y backend desplegados de forma independiente, cada uno con su propia cuenta de servicio y el mínimo de permisos que necesita.

**Base de datos gestionada con conexión privada** — Cloud SQL PostgreSQL 15, al que el backend se conecta por **socket Unix de Cloud SQL** (`/cloudsql/...`), sin exponer la base de datos a internet.

**Secretos fuera del código** — La contraseña de la base de datos y el secreto compartido entre servicios se **generan al azar** y se guardan en **Secret Manager**. Cloud Run los inyecta como referencias a secretos, nunca como texto plano, y cada servicio solo puede leer los secretos que le corresponden.

**Imágenes sin Dockerfile** — Las imágenes de contenedor se construyen con **buildpacks de Google** (Cloud Build) a partir del código Python y su `Procfile`, y se publican en Artifact Registry. Terraform reconstruye la imagen solo cuando cambia el código fuente (hash del contenido).

**Pipeline de CI que falla si algo está mal** — GitHub Actions corre en cada push y PR a `main`: estilo (`ruff`), vulnerabilidades de dependencias (`pip-audit`) y build de ambas imágenes con buildpacks.

**Corrección de seguridad del código recibido** — El código de partida traía secretos escritos directamente en el fuente y una dependencia vulnerable (`starlette==0.27.0`); ambos se resolvieron (secretos a Secret Manager y actualización a versiones sin la vulnerabilidad).

## Arquitectura

```mermaid
flowchart LR
    user(["Usuario<br/>navegador"])
    web["<b>Frontend</b><br/>Cloud Run"]
    api["<b>Backend</b><br/>Cloud Run"]
    db[("<b>Cloud SQL</b><br/>PostgreSQL 15")]
    sm["Secret Manager<br/>db-password · shared-secret"]

    user -->|HTTPS| web
    web -->|"HTTPS + X-Shared-Secret"| api
    api -->|"socket /cloudsql"| db
    sm -.->|inyección como secreto| web
    sm -.->|inyección como secreto| api
```

| Componente | Servicio de Google Cloud | Detalle |
|---|---|---|
| Frontend | Cloud Run (`frontend`) | Público (`allUsers` como `run.invoker`); sirve la web y reenvía al backend |
| Backend | Cloud Run (`backend`) | API REST; exige la cabecera `X-Shared-Secret` (401 sin ella) |
| Base de datos | Cloud SQL PostgreSQL 15 (`db-f1-micro`) | Acceso por socket Unix de Cloud SQL, no por IP pública |
| Secretos | Secret Manager | `db-password` y `shared-secret`, generados al azar |
| Imágenes | Artifact Registry + Cloud Build (buildpacks) | Sin Dockerfile; reconstrucción por hash del código |
| Permisos | IAM | Una cuenta de servicio por servicio, con el mínimo privilegio |

## Seguridad

| Decisión | Por qué |
|---|---|
| Secretos en Secret Manager, no en el código | Los valores sensibles no viven en el repositorio ni en variables en texto plano |
| Cuenta de servicio por cada servicio | El frontend solo lee `shared-secret`; el backend lee ambos secretos y es `cloudsql.client` |
| Base de datos sin acceso público directo | El backend entra por el socket de Cloud SQL, no por IP abierta a internet |
| Autenticación entre servicios | El backend responde 401 a cualquier llamada sin el `X-Shared-Secret` correcto |
| CI que bloquea | El pipeline falla ante problemas de estilo, vulnerabilidades o build roto |

## Estructura del repositorio

```text
.
├── README.md               # Este documento
├── INSTRUCCIONES.md        # Enunciado original del curso
├── ENTREGA.yaml            # ID del proyecto y URL pública del frontend
├── app/
│   ├── backend/            # API REST (FastAPI) + acceso a PostgreSQL
│   └── frontend/           # Web + reenvío de llamadas al backend
├── terraform/              # TODA la infraestructura como código
│   ├── apis.tf             # Habilitación de APIs de Google Cloud
│   ├── database.tf         # Cloud SQL PostgreSQL
│   ├── secrets.tf          # Secret Manager + contraseñas aleatorias
│   ├── images.tf           # Build con buildpacks + Artifact Registry
│   ├── cloudrun.tf         # Servicios de Cloud Run, IAM y cuentas de servicio
│   ├── evaluator.tf        # Acceso del evaluador (mínimo privilegio)
│   ├── variables.tf        # Variables de entrada
│   ├── outputs.tf          # URLs y datos del despliegue
│   └── versions.tf         # Versiones de Terraform/proveedores + backend remoto
├── .github/workflows/
│   └── ci.yml              # Pipeline: ruff + pip-audit + build
└── autocalificador/        # Rúbrica automática del curso
```

## Cómo desplegarlo

**Requisitos:** cuenta de Google Cloud con facturación, `gcloud`, `terraform` (≥ 1.9) y `git`. Autentícate una vez con `gcloud auth application-default login`.

Pasos manuales (los únicos):

1. Crear el proyecto de Google Cloud y vincular la facturación.
2. Crear el bucket de Cloud Storage para el *state* de Terraform (nombre configurado en `terraform/versions.tf`).

Luego, define tu `project_id`. Copia la plantilla y rellena tu valor (este archivo queda fuera de Git por el `.gitignore`, para no versionar datos del proyecto):

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edita terraform.tfvars 
```

Todo lo demás es Terraform:

```bash
terraform init
terraform apply   # habilita APIs, construye imágenes, crea base de datos, secretos y servicios
```

Al terminar, `terraform output frontend_url` da la URL pública. Para desmontar todo: `terraform destroy`.

## Construido con

- [Terraform](https://www.terraform.io/) — Infraestructura como código
- [Cloud Run](https://cloud.google.com/run) — Servicios serverless (frontend y backend)
- [Cloud SQL](https://cloud.google.com/sql) — PostgreSQL gestionado
- [Secret Manager](https://cloud.google.com/secret-manager) — Gestión de secretos
- [Artifact Registry](https://cloud.google.com/artifact-registry) + [Cloud Build](https://cloud.google.com/build) con buildpacks — Imágenes sin Dockerfile
- [GitHub Actions](https://github.com/features/actions) — CI (ruff, pip-audit, build)
- [FastAPI](https://fastapi.tiangolo.com/) — Framework de la aplicación (provista por el curso)

## Contexto y créditos

Proyecto académico individual del curso Servicios en la Nube (UNAL Medellín, 2026-2). El código de la aplicación (frontend y backend) y el enunciado los entregó el curso; el trabajo de infraestructura, despliegue, seguridad y automatización de este repositorio es propio. El enunciado original se conserva en [`INSTRUCCIONES.md`](./INSTRUCCIONES.md).

## Licencia

Los códigos incluidos en este repositorio que son de mi autoría están bajo la Licencia MIT.
