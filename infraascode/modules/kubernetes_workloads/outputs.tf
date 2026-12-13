output "kubernetes_namespaces" {
  description = "Names of the managed Kubernetes namespaces, keyed by namespace name."
  value = {
    for name, namespace in kubernetes_namespace.workload :
    name => namespace.metadata[0].name
  }
}
