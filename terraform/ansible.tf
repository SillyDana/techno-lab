resource "local_file" "ansible_known_hosts" {
  filename        = "${path.module}/../ansible/.known_hosts"
  content         = ""
  file_permission = "0600"
}

resource "local_file" "nftables_rules" {
  for_each = local.nodes

  filename        = "${path.module}/../ansible/roles/firewall/files/nftables-${each.key}.conf"
  content         = templatefile("${path.module}/templates/nftables-${each.key}.conf.tftpl", local.nft_vars)
  file_permission = "0644"
}

resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory/aws.ini"
  file_permission = "0644"
  content         = <<-EOF
    [bastion]
    ${module.node["bastion"].hostname} ansible_host=${module.node["bastion"].public_ip} firewall_role=bastion

    [app]
    ${module.node["app"].hostname} ansible_host=${module.node["app"].private_ip} firewall_role=app

    [db]
    ${module.node["db"].hostname} ansible_host=${module.node["db"].private_ip} firewall_role=db

    [logs]
    ${module.node["logs"].hostname} ansible_host=${module.node["logs"].private_ip} firewall_role=logs

    [private:children]
    app
    db
    logs

    [all:vars]
    ansible_user=admin
    ansible_ssh_common_args=-o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=${abspath("${path.module}/../ansible/.known_hosts")}

    [private:vars]
    ansible_ssh_common_args=-o ProxyCommand="ssh -W %h:%p -q -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=${abspath("${path.module}/../ansible/.known_hosts")} admin@${module.node["bastion"].public_ip}" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=${abspath("${path.module}/../ansible/.known_hosts")}
  EOF
}
