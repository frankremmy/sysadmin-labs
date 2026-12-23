# LXD01: one Ubuntu 24.04 server for practising LXD.
# It joins an existing public subnet and creates no network resources.

terraform {
  required_version = ">= 1.2.0"
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}

provider "oci" {
  region = var.region
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# Newest standard Ubuntu 24.04 image that supports the chosen shape (ARM or x86).
data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = var.shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "lxd01" {
  availability_domain  = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id       = var.compartment_ocid
  display_name         = "LXD01"
  shape                = var.shape
  preserve_boot_volume = false # delete the disk with the server

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_in_gbs
  }

  source_details {
    source_type = "image"
    source_id   = data.oci_core_images.ubuntu.images[0].id
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    private_ip       = var.private_ip
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data           = base64encode(file("${path.module}/cloud-init.yaml"))
  }

  # A newer image or an edited cloud-init must not rebuild a running server.
  lifecycle {
    ignore_changes = [source_details, metadata]
  }
}

output "public_ip" {
  value = oci_core_instance.lxd01.public_ip
}

output "ssh_command" {
  value = "ssh -o ProxyCommand=\"nc %h %p\" -i ~/.ssh/oci_lab ubuntu@${oci_core_instance.lxd01.public_ip}"
}
