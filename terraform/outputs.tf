output "nodes" {
  description = "Addresses of every node"
  value = {
    for key, node in module.node : key => {
      hostname   = node.hostname
      private_ip = node.private_ip
      public_ip  = node.public_ip
    }
  }
}

output "broken_ci_test" {
value=aws_nonexistent_resource.missing.id
}
