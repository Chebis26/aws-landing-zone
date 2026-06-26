# Changelog

All notable changes to this project will be documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [1.0.0] - 2026-06-26

### Added
- AWS Organizations module with full OU hierarchy
- Service Control Policies: deny-root, deny-regions, require-MFA, deny-unencrypted-S3, require-tags
- Centralized CloudTrail with KMS encryption and cross-region replication
- IAM permission boundaries and break-glass role with CloudWatch alerting
- GitHub Actions CI/CD: Terraform plan on PR, apply on merge to main
- tfsec and checkov security scanning in pipeline
- Python account inventory script (CSV + JSON export)
- Bash bootstrap script for Terraform state backend
- Architecture Decision Record: ADR-001 Multi-Account Strategy
- Deployment runbook
