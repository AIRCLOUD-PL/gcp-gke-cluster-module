# Complete GKE Example
# Regional cluster with multiple node pools (a default pool and a spot pool),
# private nodes, Workload Identity and a non-default release channel. The
# supporting VPC network and subnetwork are created directly here, rather than
# composing gcp-vpc-network-module, so the example stays self-contained and
# fast to validate.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }
}

provider "google" {
  project = "example-project"
}

# Minimal networking required by the module
resource "google_compute_network" "test" {
  name                    = "gke-complete-example"
  project                 = "example-project"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "test" {
  name                     = "gke-complete-example"
  project                  = "example-project"
  network                  = google_compute_network.test.id
  region                   = "europe-west1"
  ip_cidr_range            = "10.0.0.0/20"
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = "10.16.0.0/16"
  }

  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = "10.32.0.0/20"
  }
}

# Use the GKE module
module "gke" {
  source = "../../"

  project_id   = "example-project"
  cluster_name = "gke-complete-example"
  location     = "europe-west1"

  network    = google_compute_network.test.self_link
  subnetwork = google_compute_subnetwork.test.self_link

  pod_secondary_range_name      = "gke-pods"
  services_secondary_range_name = "gke-services"

  release_channel = "RAPID"

  enable_workload_identity = true
  enable_private_nodes     = true
  master_ipv4_cidr_block   = "172.16.0.0/28"

  deletion_protection = false

  node_pools = {
    "default" = {
      machine_type   = "e2-standard-4"
      disk_size_gb   = 100
      min_node_count = 1
      max_node_count = 5
    }

    "spot" = {
      machine_type   = "e2-standard-4"
      disk_size_gb   = 100
      min_node_count = 0
      max_node_count = 10
      spot           = true
    }
  }
}

output "cluster_id" {
  value = module.gke.cluster_id
}

output "cluster_endpoint" {
  value = module.gke.cluster_endpoint
}

output "node_pool_names" {
  value = module.gke.node_pool_names
}
