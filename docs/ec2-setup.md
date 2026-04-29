# Guía de configuración inicial de EC2 para L'APLEC

Esta guía está pensada para un administrador AWS que configura por primera vez una instancia Ubuntu EC2 (t2.micro / t3.micro, 1 GB RAM, free tier) para ejecutar el backend Django de L'APLEC.

---

## 0. Conectar a EC2

Desde tu máquina local, conéctate a la instancia con el fichero `.pem` que descargaste al crearla:

```bash
ssh -i /ruta/a/tu-clave.pem ubuntu@<EC2_IP>
```

Sustituye `/ruta/a/tu-clave.pem` por la ruta real de tu clave y `<EC2_IP>` por la IP pública de la instancia (EC2 → Instances → Public IPv4 address).

---

## 1. Crear SWAP de 2 GB (OBLIGATORIO)

La instancia solo tiene 1 GB de RAM. Sin swap, operaciones como `docker pull` o `docker compose up` pueden ser matadas por el sistema operativo por falta de memoria (OOM kill). Es imprescindible crear el swap **antes** de instalar Docker.

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
free -h   # verificar que aparece la swap
```

La última línea monta el swap automáticamente en cada reinicio del servidor.

---

## 2. Instalar Docker y Docker Compose Plugin

Instala Docker Engine directamente desde el repositorio oficial de Docker (NO usar el paquete snap de Ubuntu, que puede tener problemas de permisos y versiones).

### 2.1. Instalar prerequisitos

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg
```

### 2.2. Añadir la clave GPG de Docker

```bash
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg
```

### 2.3. Añadir el repositorio de Docker

```bash
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
```

### 2.4. Instalar Docker Engine y el plugin de Compose

```bash
sudo apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
```

### 2.5. Añadir el usuario ubuntu al grupo docker

```bash
sudo usermod -aG docker ubuntu && newgrp docker
```

### 2.6. Verificar la instalación

```bash
docker --version
docker compose version
```

---

## 3. Instalar AWS CLI

```bash
sudo apt-get install -y awscli
aws --version
```

### Credenciales para acceder a ECR

Para que la instancia pueda hacer `docker pull` desde Amazon ECR necesita credenciales AWS. Hay dos opciones:

- **Opción A (recomendada): IAM Role adjunto a la instancia**
  En la consola de AWS, asigna un IAM Role a la instancia EC2 con la política `AmazonEC2ContainerRegistryReadOnly`. La instancia obtendrá las credenciales automáticamente sin almacenar ningún secreto en el servidor.

- **Opción B: `aws configure` manual** (menos seguro)
  ```bash
  aws configure
  ```
  Introduce el Access Key ID y Secret Access Key del usuario IAM de despliegue cuando se soliciten.

---

## 4. Crear estructura de carpetas

```bash
mkdir -p ~/aplec/nginx
```

---

## 5. Copiar archivos de configuración al servidor

Ejecuta estos comandos desde tu **máquina local** (no en EC2), situado en la raíz del repositorio:

```bash
# Desde la raíz del repositorio en tu máquina local:
scp -i your-key.pem backend/docker-compose.prod.yml ubuntu@<EC2_IP>:~/aplec/
scp -i your-key.pem backend/nginx/nginx.conf ubuntu@<EC2_IP>:~/aplec/nginx/
```

---

## 6. Crear el .env de producción en EC2

```bash
nano ~/aplec/.env
```

Rellena el fichero con las siguientes variables (sustituye los valores de ejemplo por los reales):

```env
# Django
SECRET_KEY=cambia-esto-por-una-clave-secreta-larga
DEBUG=False
ALLOWED_HOSTS=<EC2_IP>,tu-dominio.com

# Base de datos (RDS)
POSTGRES_DB=aplec
POSTGRES_USER=aplec_user
POSTGRES_PASSWORD=cambia-esto
POSTGRES_HOST=<endpoint-rds>.rds.amazonaws.com
POSTGRES_PORT=5432

# AWS S3 (media files)
AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
AWS_S3_BUCKET=aplec-media
AWS_S3_REGION=eu-west-3

# CORS
CORS_ALLOWED_ORIGINS=https://tu-dominio.com,http://<EC2_IP>
```

**Consejo:** genera una `SECRET_KEY` segura con:

```bash
python3 -c "import secrets; print(secrets.token_urlsafe(50))"
```

---

## 7. Abrir puerto 80 en el Security Group

El servidor HTTP (nginx) escucha en el puerto 80. Debes abrirlo en el Security Group de la instancia:

1. AWS Console → EC2 → Security Groups
2. Selecciona el Security Group asociado a tu instancia
3. Pestaña **Inbound rules** → **Edit inbound rules** → **Add rule**
4. Configura la regla:
   - **Type:** HTTP
   - **Port:** 80
   - **Source:** 0.0.0.0/0
5. Guarda los cambios.

---

## 8. Primer arranque manual (verificación)

La primera vez, arranca los contenedores manualmente para verificar que todo funciona antes de automatizarlo con CI/CD.

```bash
cd ~/aplec

# Login a ECR (reemplaza con tu región y registry)
aws ecr get-login-password --region eu-west-3 | \
  docker login --username AWS --password-stdin <ECR_REGISTRY>

# Arrancar los contenedores
ECR_REGISTRY=<tu_registry> ECR_REPOSITORY=aplec-backend \
  docker compose -f docker-compose.prod.yml up -d

# Comprobar el estado de los contenedores
docker compose -f docker-compose.prod.yml ps

# Ver los logs del servicio web
docker compose -f docker-compose.prod.yml logs -f web

# Ejecutar las migraciones (solo la primera vez)
docker compose -f docker-compose.prod.yml exec web python manage.py migrate
```

Donde `<ECR_REGISTRY>` es la URI base del registry ECR (sin el nombre del repositorio), por ejemplo: `123456789012.dkr.ecr.eu-west-3.amazonaws.com`.

---

## 9. Configurar GitHub Secrets

Para que los workflows de CI/CD puedan desplegar automáticamente en EC2, añade los siguientes secrets en el repositorio de GitHub.

**Navegación:** GitHub → Repositorio → Settings → Secrets and variables → Actions → New repository secret

| Secret | Dónde encontrarlo |
|--------|-------------------|
| `AWS_ACCESS_KEY_ID` | IAM → Users → Security credentials |
| `AWS_SECRET_ACCESS_KEY` | Igual (solo visible en el momento de crearlo) |
| `AWS_REGION` | La región donde está tu ECR/EC2, p.ej. `eu-west-3` |
| `ECR_REGISTRY` | ECR → Repositories → URI del registry (sin el nombre del repo) |
| `ECR_REPOSITORY` | Nombre del repositorio ECR, p.ej. `aplec-backend` |
| `EC2_HOST` | EC2 → Instances → Public IPv4 address |
| `EC2_USER` | `ubuntu` |
| `EC2_SSH_KEY` | Contenido completo del fichero `.pem` (incluye las líneas `BEGIN` y `END`) |

---

*Guía generada para el proyecto L'APLEC — Universidad.*
