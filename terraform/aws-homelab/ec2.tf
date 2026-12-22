
# Find the latest Ubuntu Server 24.04 LTS AMI
data "aws_ami" "ubuntu_2404" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# First SSM test instance
resource "aws_instance" "ssm_test" {
  ami           = data.aws_ami.ubuntu_2404.id
  instance_type = "t3.micro"

  subnet_id = aws_subnet.private[0].id

  vpc_security_group_ids = [
    aws_security_group.internal.id
  ]

  iam_instance_profile = aws_iam_instance_profile.ssm_profile.name

  associate_public_ip_address = false

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm_core
  ]

  tags = {
    Name        = "${var.project_name}-ssm-test"
    Environment = "homelab"
    Purpose     = "SSM-access-test"
  }
}

