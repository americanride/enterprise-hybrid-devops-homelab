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


output "ssm_session_logs_bucket" {
  description = "S3 bucket storing Session Manager logs"
  value       = aws_s3_bucket.ssm_session_logs.id
}

output "ssm_session_manager_document" {
  description = "Session Manager logging preferences document"
  value       = aws_ssm_document.session_manager_preferences.name
}

