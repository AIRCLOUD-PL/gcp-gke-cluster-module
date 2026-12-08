<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# gcp-gke-cluster-module

**GCP GKE cluster Terraform module — parameterised, google 8.x, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/gcp-gke-cluster-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/gcp-gke-cluster-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/gcp-gke-cluster-module?sort=semver)](https://github.com/AIRCLOUD-PL/gcp-gke-cluster-module/releases)

This Terraform module creates a production-grade GKE (Google Kubernetes Engine) cluster — the GCP equivalent of [`azure-aks-module`](https://github.com/AIRCLOUD-PL/azure-aks-module). It follows the standard GKE/Terraform pattern of separating the control plane from node pools: the default node pool is removed immediately, and one or more node pools are managed independently.

## Features

- **Control Plane / Node Pool Separation**: `remove_default_node_pool = true` with independently managed `google_container_node_pool` resources, keyed by a `node_pools` map — the pattern recommended by Google's own documentation and the community module, avoiding the default pool's inflexibility
- **VPC-Native Networking**: `ip_allocation_policy` always configured against pre-allocated pod/service secondary ranges on an existing subnetwork
- **Brings Its Own Network**: This module does not create a VPC or subnetwork — it consumes one, e.g. the output of [`gcp-vpc-network-module`](https://github.com/AIRCLOUD-PL/gcp-vpc-network-module)
- **Private Nodes**: Enabled by default, with a validated `master_ipv4_cidr_block`
- **Workload Identity**: Enabled by default, so pods authenticate to GCP APIs without node-level service account keys
- **Release Channels**: Parameterised `release_channel` (`RAPID` / `REGULAR` / `STABLE`)
- **Multiple Node Pools**: Independent machine type, disk size, autoscaling bounds, auto-repair/auto-upgrade and Spot VM usage per pool
- **Enterprise Ready**: Pinned provider version, no credential outputs, explicit `deletion_protection`

## Usage

Pin the module to a release tag:

```hcl
module "gke" {
  source = "git::https://github.com/AIRCLOUD-PL/gcp-gke-cluster-module.git?ref=v1.0.0"

  project_id   = "my-gcp-project"
  cluster_name = "gke-prod"
  location     = "europe-west1"

  # network/subnetwork are expected to pre-exist, e.g. from gcp-vpc-network-module
  network    = module.vpc_network.network_self_link
  subnetwork = module.vpc_network.subnet_self_links["gke"]

  pod_secondary_range_name      = "gke-pods"
  services_secondary_range_name = "gke-services"

  master_ipv4_cidr_block = "172.16.0.0/28"

  node_pools = {
    "default" = {
      machine_type   = "e2-standard-4"
      min_node_count = 1
      max_node_count = 5
    }
  }
}
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs), [Outputs](#outputs)). Worked examples live in [`examples/`](examples/).

> **Networking prerequisite**: `network` and `subnetwork` must already exist, and the subnetwork must already carry the secondary ranges named by `pod_secondary_range_name` and `services_secondary_range_name` — this module does not create any of that. [`gcp-vpc-network-module`](https://github.com/AIRCLOUD-PL/gcp-vpc-network-module) creates exactly this shape of network, including GKE-style secondary ranges.
>
> **Deletion protection**: `deletion_protection` defaults to `true`. `terraform destroy` will fail against a cluster with it set — flip it to `false` (and apply that change) before destroying.

## Security Features

- **Private Nodes**: `enable_private_nodes` defaults to `true`; cluster nodes get no public IP addresses
- **Workload Identity**: `enable_workload_identity` defaults to `true`; node pools run with `GKE_METADATA` workload metadata mode instead of exposing the legacy metadata server
- **VPC-Native Clusters**: Pod and service IPs always come from reviewed, pre-allocated secondary ranges — never from implicit routes-based networking
- **No Default Node Pool**: The inflexible, implicitly-created default pool is removed immediately in favor of explicitly managed pools
- **No Credential Outputs**: This module never outputs `master_auth` client certificates or bearer tokens — only non-sensitive identifiers (`cluster_id`, `cluster_name`, `cluster_endpoint`, `node_pool_names`)
- **Least Privilege**: No firewall rules, service accounts or IAM bindings are created implicitly by this module

## Examples

See the [examples](./examples/) directory for complete usage examples:

- [Basic GKE](./examples/basic-gke/) — minimal regional cluster with one node pool
- [Complete GKE](./examples/complete-gke/) — multiple node pools (default + Spot), private nodes, Workload Identity, non-default release channel

## Contributing

Please read our [contributing guidelines](CONTRIBUTING.md) before submitting pull requests.

## License

This module is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## Reference

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 8.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | 8.12.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [google_container_cluster.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/container_cluster) | resource |
| [google_container_node_pool.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/container_node_pool) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Name of the GKE cluster | `string` | n/a | yes |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Prevents the cluster from being destroyed with a Terraform-level check. Must be explicitly set to false before terraform destroy will succeed against this cluster | `bool` | `true` | no |
| <a name="input_enable_private_nodes"></a> [enable\_private\_nodes](#input\_enable\_private\_nodes) | Enable private nodes, so cluster nodes get no public IP addresses | `bool` | `true` | no |
| <a name="input_enable_workload_identity"></a> [enable\_workload\_identity](#input\_enable\_workload\_identity) | Enable Workload Identity, so Kubernetes service accounts can impersonate GCP service accounts without long-lived key credentials | `bool` | `true` | no |
| <a name="input_location"></a> [location](#input\_location) | Location of the cluster: a zone (e.g. europe-west1-b) for a zonal cluster, or a region (e.g. europe-west1) for a regional cluster | `string` | n/a | yes |
| <a name="input_master_ipv4_cidr_block"></a> [master\_ipv4\_cidr\_block](#input\_master\_ipv4\_cidr\_block) | IPv4 CIDR block for the cluster's control plane, in /28, used only when enable\_private\_nodes is true. Required in that case (validated against enable\_private\_nodes via a resource precondition in main.tf) | `string` | `null` | no |
| <a name="input_network"></a> [network](#input\_network) | Self-link or ID of the VPC network the cluster attaches to. This module does not create the network - it consumes one, e.g. the output of gcp-vpc-network-module | `string` | n/a | yes |
| <a name="input_node_pools"></a> [node\_pools](#input\_node\_pools) | Map of node pools to create, keyed by logical pool name | <pre>map(object({<br/>    machine_type   = optional(string, "e2-medium")<br/>    disk_size_gb   = optional(number, 100)<br/>    min_node_count = number<br/>    max_node_count = number<br/>    auto_repair    = optional(bool, true)<br/>    auto_upgrade   = optional(bool, true)<br/>    spot           = optional(bool, false)<br/>  }))</pre> | n/a | yes |
| <a name="input_pod_secondary_range_name"></a> [pod\_secondary\_range\_name](#input\_pod\_secondary\_range\_name) | Name of the secondary IP range on the subnetwork used for pod IPs. Must already exist on the subnetwork (e.g. created by gcp-vpc-network-module) | `string` | n/a | yes |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | ID of the GCP project where the GKE cluster will be created | `string` | n/a | yes |
| <a name="input_release_channel"></a> [release\_channel](#input\_release\_channel) | GKE release channel: RAPID, REGULAR or STABLE | `string` | `"REGULAR"` | no |
| <a name="input_services_secondary_range_name"></a> [services\_secondary\_range\_name](#input\_services\_secondary\_range\_name) | Name of the secondary IP range on the subnetwork used for service IPs. Must already exist on the subnetwork (e.g. created by gcp-vpc-network-module) | `string` | n/a | yes |
| <a name="input_subnetwork"></a> [subnetwork](#input\_subnetwork) | Self-link or ID of the subnetwork the cluster attaches to. This module does not create the subnetwork - it consumes one, e.g. the output of gcp-vpc-network-module | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | The IP address of the cluster's Kubernetes API server endpoint. Not sensitive on its own, but no cluster credentials (master\_auth, client certificates or tokens) are output by this module |
| <a name="output_cluster_id"></a> [cluster\_id](#output\_cluster\_id) | The ID of the GKE cluster |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | The name of the GKE cluster |
| <a name="output_node_pool_names"></a> [node\_pool\_names](#output\_node\_pool\_names) | List of node pool names managed by this module |
<!-- END_TF_DOCS -->

---

## Part of the AIRCLOUD Terraform module catalog

Browse all modules with usage snippets in the [module catalog](https://aircloud-pl.github.io/) or on [github.com/AIRCLOUD-PL](https://github.com/AIRCLOUD-PL). Built and maintained by [AIRCLOUD](https://aircloud.com.pl): DevOps, cloud and AI engineering. Need a hand with GCP landing zones or platform engineering? See [aircloud.com.pl/consulting](https://aircloud.com.pl/consulting).
