
# ==========================================================
# Enterprise Hybrid DevOps Homelab
# CloudWatch Monitoring, EventBridge and SNS Notifications
# ==========================================================

# ----------------------------------------------------------
# 1. SNS Topic
# ----------------------------------------------------------

resource "aws_sns_topic" "homelab_alerts" {
  name = "${var.project_name}-security-alerts"

  tags = {
    Name        = "${var.project_name}-security-alerts"
    Environment = "homelab"
    Purpose     = "Security and Infrastructure Alerts"
  }
}

# ----------------------------------------------------------
# 2. Email subscription
# ----------------------------------------------------------

resource "aws_sns_topic_subscription" "email_alerts" {
  count = trimspace(var.alert_email) == "" ? 0 : 1

  topic_arn = aws_sns_topic.homelab_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# ----------------------------------------------------------
# 3. EventBridge rule for SSM activity
# ----------------------------------------------------------

resource "aws_cloudwatch_event_rule" "ssm_activity" {
  name        = "${var.project_name}-ssm-activity"
  description = "Monitor SSM session and command activity"

  event_pattern = jsonencode({
    source      = ["aws.ssm"]
    detail-type = ["AWS API Call via CloudTrail"]

    detail = {
      eventSource = ["ssm.amazonaws.com"]

      eventName = [
        "StartSession",
        "TerminateSession",
        "SendCommand"
      ]
    }
  })

  tags = {
    Environment = "homelab"
    Purpose     = "SSM Security Monitoring"
  }
}

# ----------------------------------------------------------
# 4. Send SSM events to SNS
# ----------------------------------------------------------

resource "aws_cloudwatch_event_target" "ssm_activity_sns" {
  rule      = aws_cloudwatch_event_rule.ssm_activity.name
  target_id = "SSMSecurityAlerts"
  arn       = aws_sns_topic.homelab_alerts.arn
}

# ----------------------------------------------------------
# 5. Allow EventBridge to publish to SNS
# ----------------------------------------------------------

resource "aws_sns_topic_policy" "homelab_alerts" {
  arn = aws_sns_topic.homelab_alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowEventBridgePublish"
        Effect = "Allow"

        Principal = {
          Service = "events.amazonaws.com"
        }

        Action   = "sns:Publish"
        Resource = aws_sns_topic.homelab_alerts.arn

        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_cloudwatch_event_rule.ssm_activity.arn
          }
        }
      }
    ]
  })
}

# ----------------------------------------------------------
# 6. CloudWatch alarm for EC2 status check failures
# ----------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "ec2_status_check" {
  alarm_name = "${var.project_name}-ec2-status-check-failed"

  alarm_description = "EC2 instance status check failure detected"

  namespace   = "AWS/EC2"
  metric_name = "StatusCheckFailed"

  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2

  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"

  dimensions = {
    InstanceId = aws_instance.ssm_test.id
  }

  treat_missing_data = "notBreaching"

  alarm_actions = [
    aws_sns_topic.homelab_alerts.arn
  ]

  ok_actions = [
    aws_sns_topic.homelab_alerts.arn
  ]

  tags = {
    Environment = "homelab"
    Purpose     = "EC2 Health Monitoring"
  }
}

