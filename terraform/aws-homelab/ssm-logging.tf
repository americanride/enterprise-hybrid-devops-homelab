
# ==========================================================
# Enterprise Hybrid DevOps Homelab
# AWS Systems Manager Session Manager Logging
# S3 + CloudWatch Logs + KMS Encryption
# ==========================================================

# ----------------------------------------------------------
# 1. Data Sources
# ----------------------------------------------------------

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

# ----------------------------------------------------------
# 2. Dedicated S3 Bucket for SSM Session Logs
# ----------------------------------------------------------

resource "aws_s3_bucket" "ssm_session_logs" {
  bucket = "${var.project_name}-ssm-session-logs-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name        = "${var.project_name}-ssm-session-logs"
    Environment = "homelab"
    Purpose     = "SSM Session Logging"
  }
}

# ----------------------------------------------------------
# 3. Block All Public Access
# ----------------------------------------------------------

resource "aws_s3_bucket_public_access_block" "ssm_session_logs" {
  bucket = aws_s3_bucket.ssm_session_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ----------------------------------------------------------
# 4. Enable S3 Server-Side Encryption
# ----------------------------------------------------------

resource "aws_s3_bucket_server_side_encryption_configuration" "ssm_session_logs" {
  bucket = aws_s3_bucket.ssm_session_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ----------------------------------------------------------
# 5. Enforce Bucket Ownership
# ----------------------------------------------------------

resource "aws_s3_bucket_ownership_controls" "ssm_session_logs" {
  bucket = aws_s3_bucket.ssm_session_logs.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# ----------------------------------------------------------
# 6. Enable S3 Bucket Versioning
# ----------------------------------------------------------

resource "aws_s3_bucket_versioning" "ssm_session_logs" {
  bucket = aws_s3_bucket.ssm_session_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ----------------------------------------------------------
# 7. Enforce HTTPS Access to S3 Bucket
# ----------------------------------------------------------

resource "aws_s3_bucket_policy" "ssm_session_logs" {
  bucket = aws_s3_bucket.ssm_session_logs.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"

      Resource = [
        aws_s3_bucket.ssm_session_logs.arn,
        "${aws_s3_bucket.ssm_session_logs.arn}/*"
      ]

      Condition = {
        Bool = {
          "aws:SecureTransport" = "false"
        }
      }
    }]
  })

  depends_on = [
    aws_s3_bucket_public_access_block.ssm_session_logs
  ]
}

# ----------------------------------------------------------
# 8. KMS Encryption Key for CloudWatch Session Logs
# ----------------------------------------------------------

resource "aws_kms_key" "ssm_session_logs" {
  description             = "KMS key for SSM CloudWatch session logs"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "EnableAccountAdministration"
        Effect = "Allow"

        Principal = {
          AWS = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"
        }

        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudWatchLogsEncryption"
        Effect = "Allow"

        Principal = {
          Service = "logs.${data.aws_region.current.region}.${data.aws_partition.current.dns_suffix}"
        }

        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]

        Resource = "*"

        Condition = {
          ArnEquals = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/ssm/${var.project_name}"
          }
        }
      }
    ]
  })

  tags = {
    Name        = "${var.project_name}-ssm-logs-kms"
    Environment = "homelab"
    Purpose     = "CloudWatch Log Encryption"
  }
}

# ----------------------------------------------------------
# 9. KMS Key Alias
# ----------------------------------------------------------

resource "aws_kms_alias" "ssm_session_logs" {
  name          = "alias/${var.project_name}-ssm-session-logs"
  target_key_id = aws_kms_key.ssm_session_logs.key_id
}

# ----------------------------------------------------------
# 10. CloudWatch Log Group for SSM Sessions
# ----------------------------------------------------------

resource "aws_cloudwatch_log_group" "ssm_session_logs" {
  name              = "/aws/ssm/${var.project_name}"
  retention_in_days = 30

  # Associate KMS encryption key
  kms_key_id = aws_kms_key.ssm_session_logs.arn

  tags = {
    Name        = "${var.project_name}-ssm-session-logs"
    Environment = "homelab"
    Purpose     = "SSM Session Monitoring"
  }
}

# ----------------------------------------------------------
# 11. IAM Permissions for SSM Session Logging
# ----------------------------------------------------------

resource "aws_iam_role_policy" "ssm_session_logging" {
  name = "${var.project_name}-ssm-session-logging"
  role = aws_iam_role.ssm_ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowSessionLogBucketAccess"
        Effect = "Allow"

        Action = [
          "s3:GetBucketLocation",
          "s3:GetEncryptionConfiguration"
        ]

        Resource = aws_s3_bucket.ssm_session_logs.arn
      },
      {
        Sid    = "AllowSessionLogUpload"
        Effect = "Allow"

        Action = [
          "s3:PutObject"
        ]

        Resource = "${aws_s3_bucket.ssm_session_logs.arn}/sessions/*"
      },
      {
        Sid    = "AllowCloudWatchSessionLogging"
        Effect = "Allow"

        Action = [
          "logs:CreateLogStream",
          "logs:DescribeLogStreams",
          "logs:PutLogEvents"
        ]

        Resource = "${aws_cloudwatch_log_group.ssm_session_logs.arn}:*"
      },
      {
        Sid    = "AllowCloudWatchLogGroupDiscovery"
        Effect = "Allow"

        Action = [
          "logs:DescribeLogGroups"
        ]

        Resource = "*"
      }
    ]
  })
}

# ----------------------------------------------------------
# 12. Configure Session Manager Logging Preferences
# ----------------------------------------------------------

resource "aws_ssm_document" "session_manager_preferences" {
  name            = "SSM-SessionManagerRunShell"
  document_type   = "Session"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "1.0"

    description = "Enterprise Hybrid DevOps Homelab Session Manager preferences"

    sessionType = "Standard_Stream"

    inputs = {
      # S3 Session Logging
      s3BucketName        = aws_s3_bucket.ssm_session_logs.id
      s3KeyPrefix         = "sessions/"
      s3EncryptionEnabled = true

      # CloudWatch Session Logging
      cloudWatchLogGroupName      = aws_cloudwatch_log_group.ssm_session_logs.name
      cloudWatchEncryptionEnabled = true
      cloudWatchStreamingEnabled  = true
    }
  })

  depends_on = [
    aws_iam_role_policy.ssm_session_logging,
    aws_s3_bucket_policy.ssm_session_logs,
    aws_cloudwatch_log_group.ssm_session_logs
  ]
}

