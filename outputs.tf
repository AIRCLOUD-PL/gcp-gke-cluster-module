output "cluster_id" {
  description = "The ID of the GKE cluster"
  value       = google_container_cluster.this.id
}

output "cluster_name" {
  description = "The name of the GKE cluster"
  value       = google_container_cluster.this.name
}

output "cluster_endpoint" {
  description = "The IP address of the cluster's Kubernetes API server endpoint. Not sensitive on its own, but no cluster credentials (master_auth, client certificates or tokens) are output by this module"
  value       = google_container_cluster.this.endpoint
}

output "node_pool_names" {
  description = "List of node pool names managed by this module"
  value       = [for k, v in google_container_node_pool.this : v.name]
}
