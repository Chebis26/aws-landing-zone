output "organization_id" {
  description = "The ID of the AWS Organization"
  value       = aws_organizations_organization.root.id
}

output "root_id" {
  description = "The ID of the Organization root"
  value       = aws_organizations_organization.root.roots[0].id
}

output "security_ou_id" {
  description = "The ID of the Security OU"
  value       = aws_organizations_organizational_unit.security.id
}

output "infrastructure_ou_id" {
  description = "The ID of the Infrastructure OU"
  value       = aws_organizations_organizational_unit.infrastructure.id
}

output "workloads_prod_ou_id" {
  description = "The ID of the Production workloads OU"
  value       = aws_organizations_organizational_unit.workloads_prod.id
}

output "workloads_nonprod_ou_id" {
  description = "The ID of the NonProduction workloads OU"
  value       = aws_organizations_organizational_unit.workloads_nonprod.id
}

output "log_archive_account_id" {
  description = "The account ID of the Log Archive account"
  value       = aws_organizations_account.log_archive.id
}

output "security_tooling_account_id" {
  description = "The account ID of the Security Tooling account"
  value       = aws_organizations_account.security_tooling.id
}
