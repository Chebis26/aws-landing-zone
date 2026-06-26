variable "prefix" {
  description = "Naming prefix for all resources"
  type        = string
}

variable "log_archive_account_id" {
  description = "AWS Account ID of the Log Archive account"
  type        = string
}

variable "management_account_id" {
  description = "AWS Account ID of the Management account"
  type        = string
}
