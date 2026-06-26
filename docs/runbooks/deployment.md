# Deployment Runbook — AWS Landing Zone

## Prerequisites Checklist

- [ ] AWS Management Account with Organizations enabled
- [ ] AWS CLI v2 configured with management account credentials
- [ ] Terraform >= 1.7 installed
- [ ] Python >= 3.11 installed
- [ ] 4+ email addresses for member accounts (unique per AWS account)
- [ ] MFA device configured on management account root

## Step 1 — Bootstrap State Backend

```bash
cd scripts/bash
chmod +x bootstrap.sh
export AWS_PROFILE=management-account
./bootstrap.sh
```

Update `terraform/environments/prod/main.tf` with the bucket name printed.

## Step 2 — Configure Variables

```bash
cp terraform/environments/prod/terraform.tfvars.example \
   terraform/environments/prod/terraform.tfvars
```

Edit `terraform.tfvars` with your values (never commit this file).

## Step 3 — Initialize and Plan

```bash
cd terraform/environments/prod
terraform init
terraform validate
terraform plan -out=tfplan
```

Review the plan carefully — pay attention to:
- Number of accounts being created
- SCP attachments and their targets
- S3 bucket names (must be globally unique)

## Step 4 — Apply

```bash
terraform apply tfplan
```

Expected time: 15-25 minutes (account creation is the bottleneck).

## Step 5 — Verify

```bash
# Check Organizations structure
aws organizations list-accounts --query 'Accounts[*].[Id,Name,Status]' --output table

# Verify SCPs are attached
aws organizations list-policies --filter SERVICE_CONTROL_POLICY \
  --query 'Policies[*].[Name,Description]' --output table

# Run inventory script
cd ../../scripts/python
python3 account_inventory.py
```

## Rollback Procedure

Terraform cannot delete AWS accounts. If rollback is needed:
1. Move accounts to `Suspended` OU via console
2. Remove Terraform resources that can be destroyed: `terraform destroy -target=module.scp`
3. Contact AWS Support to close newly created accounts within 90 days

## Post-Deployment Tasks

- [ ] Enable GuardDuty in Security Tooling account (delegated admin)
- [ ] Enable Security Hub with CIS benchmark
- [ ] Configure IAM Identity Center (SSO)
- [ ] Set up VPC in Shared Services account
- [ ] Configure Transit Gateway
- [ ] Enable AWS Config with managed rules
