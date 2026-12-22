output "ssm_test_instance_id" {
  description = "SSM test EC2 instance ID"
  value       = aws_instance.ssm_test.id
}

output "ssm_test_private_ip" {
  description = "Private IP of SSM test instance"
  value       = aws_instance.ssm_test.private_ip
}

output "ssm_test_ami_id" {
  description = "Ubuntu 24.04 AMI ID"
  value       = data.aws_ami.ubuntu_2404.id
}
