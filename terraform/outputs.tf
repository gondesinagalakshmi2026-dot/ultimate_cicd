output "jenkins_ip" {
  value = aws_instance.jenkins_server.public_ip
}

output "master_ip" {
  value = aws_instance.master_server.public_ip
}

output "worker_ip" {
  value = aws_instance.worker_server.public_ip
}

output "monitoring_ip" {
  value = aws_instance.monitoring_server.public_ip
}
