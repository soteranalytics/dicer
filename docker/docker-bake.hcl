# Build the Assigner image locally as dicer-assigner:local:
#   docker buildx bake --file docker/docker-bake.hcl --load
# TAG=name:tag picks another tag.

variable "TAG" {
  default = "dicer-assigner:local"
}

target "docker-metadata-action" {
  tags = [TAG]
}

target "dicer-assigner" {
  inherits   = ["docker-metadata-action"]
  context    = "."
  dockerfile = "docker/dicer-assigner/Dockerfile"
}

group "default" {
  targets = ["dicer-assigner"]
}
