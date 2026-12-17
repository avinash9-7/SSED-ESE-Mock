terraform {
  required_version = ">= 1.9.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "3.6.2"
    }
  }
}
provider "docker" {}

variable "revision" { default = "one" }
variable "db_password" { sensitive = true }
variable "jwt_secret" { sensitive = true }

resource "docker_network" "app" { name = "taskflow-submission-tf" }

locals {
  images = {
    postgres = "postgres:16-alpine"
    redis    = "redis:7-alpine"
    backend  = "localhost:5000/taskflow-submission-backend:1.0.0"
    frontend = "localhost:5000/taskflow-submission-frontend:1.0.0"
  }
}
data "docker_image" "app" {
  for_each = local.images
  name     = each.value
}
resource "docker_volume" "db" { name = "taskflow-submission-tf-data" }
resource "docker_container" "postgres" {
  name  = "taskflow-submission-tf-db"
  image = data.docker_image.app["postgres"].id
  env   = ["POSTGRES_USER=taskflow_user", "POSTGRES_DB=taskflow", "POSTGRES_PASSWORD=${var.db_password}"]
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["postgres"]
  }
  volumes {
    volume_name    = docker_volume.db.name
    container_path = "/var/lib/postgresql/data"
  }
  volumes {
    host_path      = abspath("${path.module}/../backend/db/init.sql")
    container_path = "/docker-entrypoint-initdb.d/init.sql"
    read_only      = true
  }
}
resource "docker_container" "redis" {
  name  = "taskflow-submission-tf-redis"
  image = data.docker_image.app["redis"].id
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["redis"]
  }
}
resource "docker_container" "backend" {
  name       = "taskflow-submission-tf-api"
  image      = data.docker_image.app["backend"].id
  env        = ["DATABASE_URL=postgresql://taskflow_user:${urlencode(var.db_password)}@postgres:5432/taskflow", "REDIS_URL=redis://redis:6379", "JWT_SECRET=${var.jwt_secret}"]
  depends_on = [docker_container.postgres, docker_container.redis]
  networks_advanced {
    name    = docker_network.app.name
    aliases = ["backend"]
  }
}
resource "docker_container" "frontend" {
  name       = "taskflow-submission-tf-web"
  image      = data.docker_image.app["frontend"].id
  depends_on = [docker_container.backend]
  networks_advanced { name = docker_network.app.name }
  labels {
    label = "revision"
    value = var.revision
  }
  ports {
    ip       = "127.0.0.1"
    internal = 80
    external = 18082
  }
}
output "app_url" { value = "http://127.0.0.1:${docker_container.frontend.ports[0].external}" }
