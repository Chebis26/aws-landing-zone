variable "prefix" {
  description = "Naming prefix for resources"
  type        = string
  default     = "enterprise"
}

variable "primary_region" {
  description = "Primary AWS region"
  type        = string
  default     = "us-east-1"
}

variable "dr_region" {
  description = "Disaster recovery AWS region"
  type        = string
  default     = "us-west-2"
}

variable "allowed_regions" {
  description = "Regions permitted by SCP"
  type        = list(string)
  default     = ["us-east-1", "us-east-2", "us-west-2", "eu-west-1"]
}

variable "log_archive_email" {
  description = "Email for Log Archive account"
  type        = string
}

variable "security_tooling_email" {
  description = "Email for Security Tooling account"
  type        = string
}

variable "shared_services_email" {
  description = "Email for Shared Services account"
  type        = string
}

variable "security_alerts_email" {
  description = "Email for security alert notifications"
  type        = string
}

variable "security_audit_external_id" {
  description = "External ID for Security Audit cross-account role"
  type        = string
  sensitive   = true
}
