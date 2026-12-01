# GPR cloud VM image: Ubuntu 24.04 + gpr daemon + ACP adapters + agent CLIs
# + language runtimes (Node, Python, Go, Rust, Java, Bun, uv, Docker).
#
# Customer VMs boot from this image, so nothing is installed at boot. CI builds
# it in the public GetPullRequest/cli repo (workflow/build-cloud-image.yml, synced
# there by toga's sync-gpr-cloud-image workflow). To build it by hand after
# the landing zone exists (it publishes into that stack's gallery):
#
#   az login
#   cd apps/gpr/infra/azure/image
#   packer init .
#   packer build \
#     -var subscription_id=$(terraform -chdir=.. output -raw subscription_id) \
#     -var gallery_name=$(terraform -chdir=.. output -raw gallery_name) \
#     -var image_version=1.0.0 .
#
# Point the backend at the image definition so new VMs boot the newest version
# (append /versions/<v> to pin one instead):
#
#   GPR_AZURE_GALLERY_IMAGE_ID=$(terraform -chdir=.. output -raw gallery_image_definition_id)
#
# Agent versions live in agents.env. Bump one there, build a new image_version,
# and roll the backend setting; existing VMs keep their disk until recreated.
# With no image set, cloud-init installs the same things at first boot
# (backend/app/services/cloud_machines/cloud_init.py); keep the two in step.

packer {
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "~> 2.1"
    }
  }
}

variable "subscription_id" {
  type = string
}

variable "resource_group" {
  type    = string
  default = "gpr-dataplane-prod"
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "gallery_name" {
  type = string
}

variable "image_name" {
  type    = string
  default = "gpr-daemon"
}

variable "image_version" {
  type        = string
  description = "Semantic version for the gallery image, e.g. 1.0.0."
}

variable "gpr_version" {
  type        = string
  description = "gpr release to bake in. latest resolves through the release manifest."
  default     = "latest"
}

variable "build_vm_size" {
  type    = string
  default = "Standard_D4s_v5"
}

source "azure-arm" "gpr" {
  use_azure_cli_auth = true
  subscription_id    = var.subscription_id
  vm_size            = var.build_vm_size

  # Build inside the data plane resource group so the CI identity only needs
  # rights there; Packer cleans up its temporary VM, disk, NIC and IP.
  build_resource_group_name = var.resource_group

  os_type         = "Linux"
  image_publisher = "Canonical"
  image_offer     = "ubuntu-24_04-lts"
  image_sku       = "server"

  # The build VM is temporary. It is not a customer VM; its public IP goes away
  # with it.
  azure_tags = {
    product   = "gpr"
    component = "image-build"
  }

  shared_image_gallery_destination {
    subscription         = var.subscription_id
    resource_group       = var.resource_group
    gallery_name         = var.gallery_name
    image_name           = var.image_name
    image_version        = var.image_version
    replication_regions  = [var.location]
    storage_account_type = "Standard_LRS"
  }
}

build {
  sources = ["source.azure-arm.gpr"]

  provisioner "file" {
    source      = "agents.env"
    destination = "/tmp/agents.env"
  }

  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }}; sudo -E sh -c '{{ .Vars }} {{ .Path }}'"
    environment_vars = [
      "GPR_VERSION=${var.gpr_version}",
      "DEBIAN_FRONTEND=noninteractive",
    ]
    scripts = [
      "scripts/base.sh",
      "scripts/runtimes.sh",
      "scripts/agents.sh",
      "scripts/gpr.sh",
      "scripts/verify.sh",
    ]
  }

  # Generalize last: removes the build user, SSH host keys and machine id so
  # every customer VM gets its own.
  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }}; sudo -E sh -c '{{ .Vars }} {{ .Path }}'"
    inline = [
      "rm -f /tmp/agents.env",
      "/usr/sbin/waagent -force -deprovision+user && export HISTSIZE=0 && sync",
    ]
    inline_shebang = "/bin/sh -x"
  }
}
