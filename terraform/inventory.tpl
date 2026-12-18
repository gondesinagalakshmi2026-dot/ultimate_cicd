[jenkins]
${jenkins_ip}

[k8s_master]
${master_ip}

[k8s_worker]
${worker_ip}

[monitoring]
${monitoring_ip}

[all:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=/home/jscpce/ultimate_cicd/terraform/cicd-key
