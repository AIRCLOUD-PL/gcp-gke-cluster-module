# Basic GKE Example
# Minimal regional cluster with a single node pool. The supporting VPC network
# and subnetwork (with the secondary ranges GKE needs) are created directly
# here, rather than composing gcp-vpc-network-module, so the example stays
# self-contained and fast to validate.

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
  name                    = "gke-basic-example"
  project                 = "example-project"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "test" {
  name          = "gke-basic-example"
  project       = "example-project"
  network       = google_compute_network.test.id
  region        = "europe-west1"
  ip_cidr_range = "10.0.0.0/20"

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
  cluster_name = "gke-basic-example"
  location     = "europe-west1"

  network    = google_compute_network.test.self_link
  subnetwork = google_compute_subnetwork.test.self_link

  pod_secondary_range_name      = "gke-pods"
  services_secondary_range_name = "gke-services"

  master_ipv4_cidr_block = "172.16.0.0/28"
  deletion_protection    = false

  node_pools = {
    "default" = {
      machine_type   = "e2-medium"
      min_node_count = 1
      max_node_count = 3
    }
  }
}

output "cluster_id" {
  value = module.gke.cluster_id
}

output "node_pool_names" {
  value = module.gke.node_pool_names
}
