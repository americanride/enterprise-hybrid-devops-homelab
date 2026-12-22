resource "aws_key_pair" "homelab" {
  key_name = "${var.project_name}-key"

  public_key = file(
    pathexpand("~/.ssh/enterprise-homelab-key.pub")
  )

  tags = {
    Name        = "${var.project_name}-key"
    Environment = "homelab"
  }
}
