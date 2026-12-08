# GCP GKE Cluster Module
# Creates a VPC-native GKE cluster with the default node pool removed, and one or
# more independently managed node pools (the standard GKE/Terraform pattern).

# GKE Cluster (control plane only - node pools are managed separately below)
resource "google_container_cluster" "this" {
  name     = var.cluster_name
  project  = var.project_id
  location = var.location

  network    = var.network
  subnetwork = var.subnetwork

  # The default node pool is inflexible (it can't be independently resized or
  # upgraded per-pool), so it is removed immediately in favor of the node pools
  # managed by google_container_node_pool below. initial_node_count = 1 is
  # required by the provider even though the pool it creates is deleted straight
  # away - a well-known GKE/Terraform quirk.
  remove_default_node_pool = true
  initial_node_count       = 1

  deletion_protection = var.deletion_protection

  # VPC-native networking: pod/service IPs come from pre-allocated secondary
  # ranges on the subnetwork rather than routes-based networking.
  ip_allocation_policy {
    cluster_secondary_range_name  = var.pod_secondary_range_name
    services_secondary_range_name = var.services_secondary_range_name
  }

  release_channel {
    channel = var.release_channel
  }

  dynamic "workload_identity_config" {
    for_each = var.enable_workload_identity ? [1] : []
    content {
      workload_pool = "${var.project_id}.svc.id.goog"
    }
  }

  dynamic "private_cluster_config" {
    for_each = var.enable_private_nodes ? [1] : []
    content {
      enable_private_nodes   = true
      master_ipv4_cidr_block = var.master_ipv4_cidr_block
    }
  }

  lifecycle {
    precondition {
      condition     = !var.enable_private_nodes || var.master_ipv4_cidr_block != null
      error_message = "master_ipv4_cidr_block must be set when enable_private_nodes is true."
    }
  }
}

# Node Pools
resource "google_container_node_pool" "this" {
  for_each = var.node_pools

  name     = each.key
  project  = var.project_id
  cluster  = google_container_cluster.this.name
  location = var.location

  autoscaling {
    min_node_count = each.value.min_node_count
    max_node_count = each.value.max_node_count
  }

  management {
    auto_repair  = each.value.auto_repair
    auto_upgrade = each.value.auto_upgrade
  }

  node_config {
    machine_type = each.value.machine_type
    disk_size_gb = each.value.disk_size_gb
    spot         = each.value.spot

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    dynamic "workload_metadata_config" {
      for_each = var.enable_workload_identity ? [1] : []
      content {
        mode = "GKE_METADATA"
      }
    }
  }
}
