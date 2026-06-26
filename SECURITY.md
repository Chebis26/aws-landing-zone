# Security Policy

## Security Controls in This Repository

| Control | Implementation |
|---------|---------------|
| No secrets in code | All sensitive values via variables marked `sensitive = true` |
| SCP guardrails | Deny root, require MFA, region restriction, encryption enforcement |
| Immutable logs | CloudTrail with log file validation + MFA-delete on S3 |
| Least privilege | Permission boundaries applied to all delegated roles |
| Break-glass alerting | CloudWatch alarm on emergency role assumption |
| CI/CD scanning | tfsec + checkov on every PR |

## Reporting a Vulnerability

If you discover a security vulnerability in this repository, please **do not open a public issue**.

Email: security@your-domain.com

Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

You will receive a response within 48 hours.

## Sensitive Files — Never Commit

- `*.tfvars` (excluded by .gitignore)
- `*.pem`, `*.key` — SSH/TLS private keys
- `credentials`, `.aws/credentials`
- Any file containing account IDs, email addresses, or external IDs
