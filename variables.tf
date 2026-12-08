# GCP GKE Cluster Module Variables

variable "project_id" {
  description = "ID of the GCP project where the GKE cluster will be created"
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "location" {
  description = "Location of the cluster: a zone (e.g. europe-west1-b) for a zonal cluster, or a region (e.g. europe-west1) for a regional cluster"
  type        = string
}

variable "network" {
  description = "Self-link or ID of the VPC network the cluster attaches to. This module does not create the network - it consumes one, e.g. the output of gcp-vpc-network-module"
  type        = string
}

variable "subnetwork" {
  description = "Self-link or ID of the subnetwork the cluster attaches to. This module does not create the subnetwork - it consumes one, e.g. the output of gcp-vpc-network-module"
  type        = string
}

variable "pod_secondary_range_name" {
  description = "Name of the secondary IP range on the subnetwork used for pod IPs. Must already exist on the subnetwork (e.g. created by gcp-vpc-network-module)"
  type        = string
}

variable "services_secondary_range_name" {
  description = "Name of the secondary IP range on the subnetwork used for service IPs. Must already exist on the subnetwork (e.g. created by gcp-vpc-network-module)"
  type        = string
}

variable "release_channel" {
  description = "GKE release channel: RAPID, REGULAR or STABLE"
  type        = string
  default     = "REGULAR"
  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "Release channel must be one of: RAPID, REGULAR, STABLE."
  }
}

variable "enable_workload_identity" {
  description = "Enable Workload Identity, so Kubernetes service accounts can impersonate GCP service accounts without long-lived key credentials"
  type        = bool
  default     = true
}

variable "enable_private_nodes" {
  description = "Enable private nodes, so cluster nodes get no public IP addresses"
  type        = bool
  default     = true
}

variable "master_ipv4_cidr_block" {
  description = "IPv4 CIDR block for the cluster's control plane, in /28, used only when enable_private_nodes is true. Required in that case (validated against enable_private_nodes via a resource precondition in main.tf)"
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Prevents the cluster from being destroyed with a Terraform-level check. Must be explicitly set to false before terraform destroy will succeed against this cluster"
  type        = bool
  default     = true
}

variable "node_pools" {
  description = "Map of node pools to create, keyed by logical pool name"
  type = map(object({
    machine_type   = optional(string, "e2-medium")
    disk_size_gb   = optional(number, 100)
    min_node_count = number
    max_node_count = number
    auto_repair    = optional(bool, true)
    auto_upgrade   = optional(bool, true)
    spot           = optional(bool, false)
  }))
}
