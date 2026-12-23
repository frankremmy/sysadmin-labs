# Resource Manager fills in the first three.
variable "tenancy_ocid" {
  type = string
}

variable "compartment_ocid" {
  type = string
}

variable "region" {
  type = string
}

# Used only to filter the subnet list in the console form.
variable "vcn_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "ssh_public_key" {
  type = string

  validation {
    condition     = can(regex("^ssh-(ed25519|rsa) AAAA", var.ssh_public_key))
    error_message = "Paste the public key itself. It starts with ssh-ed25519 AAAA."
  }
}

variable "private_ip" {
  type    = string
  default = "10.10.10.40"
}

variable "shape" {
  type    = string
  default = "VM.Standard.A1.Flex"
}

variable "ocpus" {
  type    = number
  default = 1
}

variable "memory_in_gbs" {
  type    = number
  default = 8
}
