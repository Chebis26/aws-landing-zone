variable "root_id" {
  description = "The ID of the Organizations root"
  type        = string
}

variable "workloads_ou_id" {
  description = "The ID of the Workloads OU"
  type        = string
}

variable "allowed_regions" {
  description = "List of allowed AWS regions"
  type        = list(string)
  default     = ["us-east-1", "us-east-2", "us-west-2", "eu-west-1"]
}
