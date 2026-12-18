terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
provider "aws" {
  region = "ap-south-1"
}

data "aws_ami" "ubuntu" {
  most_recent = true

  owners = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_vpc" "cicd_vpc" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "cicd_vpc"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.cicd_vpc.id

  tags = {
    Name = "cicd_igw"
  }
}

resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.cicd_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public_subnet"
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.cicd_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = {
    Name = "public-rt"
  }
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_security_group" "cicd_sg" {
  name   = "devops-sg"
  vpc_id = aws_vpc.cicd_vpc.id
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "jenkins" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8080
  to_port           = 8080
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "sonar" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 9000
  to_port           = 9000
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nexus" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8081
  to_port           = 8081
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "grafana" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 3000
  to_port           = 3000
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "prometheus" {
  security_group_id = aws_security_group.cicd_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 9090
  to_port           = 9090
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "k8s_api" {
  security_group_id = aws_security_group.cicd_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 6443
  to_port     = 6443
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "nodeport" {
  security_group_id = aws_security_group.cicd_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 30000
  to_port     = 32767
  ip_protocol = "tcp"
}



resource "aws_vpc_security_group_egress_rule" "all_outbound" {
  security_group_id = aws_security_group.cicd_sg.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}


resource "aws_key_pair" "key" {
  key_name   = "cicd"
  public_key = file("cicd-key.pub")
}

resource "aws_instance" "jenkins_server" {

  ami           = data.aws_ami.ubuntu.id
  instance_type = "m7i-flex.large"

  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.cicd_sg.id]
  key_name               = aws_key_pair.key.key_name

  user_data = <<-EOF
  #!/bin/bash
  apt update -y
  apt install -y openjdk-17-jdk
  apt install -y docker.io
  apt install -y ansible

  systemctl enable docker
  systemctl start docker
  EOF

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = {
    Name = "jenkins-server"
  }
}

resource "aws_instance" "master_server" {

  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"

  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.cicd_sg.id]
  key_name               = aws_key_pair.key.key_name

  user_data = <<-EOF
#!/bin/bash

apt update -y

apt install -y docker.io curl gpg
systemctl enable docker
systemctl start docker

mkdir -p /etc/apt/keyrings

curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | \
gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /" > /etc/apt/sources.list.d/kubernetes.list

apt update -y

apt install -y kubeadm kubelet kubectl

apt-mark hold kubeadm kubelet kubectl
EOF

  tags = {
    Name = "K8-Master"
  }
}

resource "aws_instance" "worker_server" {

  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"

  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.cicd_sg.id]
  key_name               = aws_key_pair.key.key_name

  user_data = <<-EOF
#!/bin/bash

apt update -y

apt install -y docker.io curl gpg
systemctl enable docker
systemctl start docker

mkdir -p /etc/apt/keyrings

curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | \
gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /" > /etc/apt/sources.list.d/kubernetes.list

apt update -y

apt install -y kubeadm kubelet kubectl

apt-mark hold kubeadm kubelet kubectl
EOF

  tags = {
    Name = "K8-Worker"
  }
}

resource "aws_instance" "monitoring_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"

  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.cicd_sg.id]
  key_name               = aws_key_pair.key.key_name

  tags = {
    Name = "Monitoring"
  }
}
