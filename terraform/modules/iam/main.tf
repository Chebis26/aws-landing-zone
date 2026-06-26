data "aws_caller_identity" "current" {}

# Permission boundary — applied to all delegated IAM roles
resource "aws_iam_policy" "developer_boundary" {
  name        = "DeveloperPermissionBoundary"
  description = "Permission boundary for developer IAM roles — prevents privilege escalation"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowDeveloperServices"
        Effect = "Allow"
        Action = [
          "ec2:*", "s3:*", "rds:*", "lambda:*",
          "ecs:*", "eks:*", "ecr:*", "logs:*",
          "cloudwatch:*", "xray:*", "sqs:*", "sns:*",
          "dynamodb:*", "secretsmanager:GetSecretValue",
          "kms:Decrypt", "kms:GenerateDataKey"
        ]
        Resource = ["*"]
      },
      {
        Sid    = "DenyPrivilegeEscalation"
        Effect = "Deny"
        Action = [
          "iam:CreateUser", "iam:DeleteUser",
          "iam:AttachUserPolicy", "iam:DetachUserPolicy",
          "iam:PutUserPolicy", "iam:DeleteUserPolicy",
          "iam:CreateGroup", "iam:DeleteGroup",
          "iam:AttachGroupPolicy", "iam:DetachGroupPolicy",
          "iam:CreateRole", "iam:DeleteRole",
          "iam:AttachRolePolicy", "iam:DetachRolePolicy",
          "iam:PutRolePolicy", "iam:DeleteRolePolicy",
          "iam:PassRole", "iam:CreateAccessKey",
          "organizations:*", "account:*"
        ]
        Resource = ["*"]
      },
      {
        Sid      = "DenyBillingAccess"
        Effect   = "Deny"
        Action   = ["aws-portal:*", "budgets:ModifyBudget", "ce:CreateCostCategoryDefinition"]
        Resource = ["*"]
      }
    ]
  })
}

# Cross-account role for Security Tooling account to assume into member accounts
resource "aws_iam_role" "security_audit" {
  name                 = "SecurityAuditRole"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${var.security_tooling_account_id}:root"
      }
      Action = "sts:AssumeRole"
      Condition = {
        Bool = {
          "aws:MultiFactorAuthPresent" = "true"
        }
        StringEquals = {
          "sts:ExternalId" = var.security_audit_external_id
        }
      }
    }]
  })

  tags = {
    Purpose   = "Cross-account security audit access"
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "security_audit_readonly" {
  role       = aws_iam_role.security_audit.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

resource "aws_iam_role_policy_attachment" "security_audit_view_only" {
  role       = aws_iam_role.security_audit.name
  policy_arn = "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"
}

# Break-glass emergency access role
resource "aws_iam_role" "break_glass" {
  name                 = "BreakGlassAdminRole"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      }
      Action = "sts:AssumeRole"
      Condition = {
        Bool = {
          "aws:MultiFactorAuthPresent" = "true"
        }
      }
    }]
  })

  tags = {
    Purpose   = "Emergency break-glass admin access — usage triggers alerts"
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "break_glass_admin" {
  role       = aws_iam_role.break_glass.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# CloudWatch alarm for break-glass role usage
resource "aws_cloudwatch_metric_alarm" "break_glass_usage" {
  alarm_name          = "BreakGlassRoleUsed"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "CallCount"
  namespace           = "CloudTrailMetrics"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "ALERT: Break-glass admin role has been assumed — immediate investigation required"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]
  ok_actions          = [aws_sns_topic.security_alerts.arn]
}

resource "aws_cloudwatch_log_metric_filter" "break_glass" {
  name           = "BreakGlassRoleUsage"
  pattern        = "{ $.userIdentity.sessionContext.sessionIssuer.arn = \"*BreakGlassAdminRole*\" }"
  log_group_name = var.cloudtrail_log_group_name

  metric_transformation {
    name      = "CallCount"
    namespace = "CloudTrailMetrics"
    value     = "1"
  }
}

resource "aws_sns_topic" "security_alerts" {
  name              = "security-alerts"
  kms_master_key_id = var.kms_key_id

  tags = {
    Purpose   = "Security event notifications"
    ManagedBy = "Terraform"
  }
}

resource "aws_sns_topic_subscription" "security_alerts_email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.security_alerts_email
}
