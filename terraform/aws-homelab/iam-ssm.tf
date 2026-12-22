
# IAM role for EC2 Systems Manager access
resource "aws_iam_role" "ssm_ec2_role" {
  name = "${var.project_name}-ssm-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Name        = "${var.project_name}-ssm-role"
    Environment = "homelab"
  }
}

# Attach AWS managed SSM permissions
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role = aws_iam_role.ssm_ec2_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Create EC2 instance profile
resource "aws_iam_instance_profile" "ssm_profile" {
  name = "${var.project_name}-ssm-instance-profile"

  role = aws_iam_role.ssm_ec2_role.name
}

