variable "security_tooling_account_id" {
  description = "AWS Account ID of the Security Tooling account"
  type        = string
}

variable "security_audit_external_id" {
  description = "External ID for cross-account Security Audit role assumption"
  type        = string
  sensitive   = true
}

variable "security_alerts_email" {
  description = "Email address for security alert SNS notifications"
  type        = string
}

variable "kms_key_id" {
  description = "KMS key ID for SNS topic encryption"
  type        = string
}

variable "cloudtrail_log_group_name" {
  description = "CloudWatch Log Group name for CloudTrail logs"
  type        = string
}
