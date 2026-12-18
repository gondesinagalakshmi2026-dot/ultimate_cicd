resource "local_file" "inventory" {
  content = templatefile("${path.module}/inventory.tpl", {
    jenkins_ip    = aws_instance.jenkins_server.public_ip
    master_ip     = aws_instance.master_server.public_ip
    worker_ip     = aws_instance.worker_server.public_ip
    monitoring_ip = aws_instance.monitoring_server.public_ip
  })

  filename = "../ansible/inventory.ini"
}
