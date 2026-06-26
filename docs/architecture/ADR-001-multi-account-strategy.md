# ADR-001: Multi-Account AWS Strategy

**Status:** Accepted  
**Date:** 2026-06-26  
**Deciders:** Cloud Architecture Team

## Context

The organization is expanding its AWS footprint and requires a governance model that enforces security controls, enables team autonomy, provides clear cost attribution, and scales to hundreds of accounts without manual overhead.

## Decision

Adopt an AWS Organizations multi-account structure using AWS Control Tower as the management plane, with Organizational Units aligned to business domains and security classification.

## OU Structure

```
Root
├── Security/
│   ├── log-archive          (Immutable centralized logs)
│   └── security-tooling     (GuardDuty, Security Hub, etc.)
├── Infrastructure/
│   └── shared-services      (DNS, Transit Gateway, Shared VPCs)
├── Workloads/
│   ├── Production/          (Prod workload accounts)
│   └── NonProduction/       (Dev, test, staging accounts)
└── Sandbox/                 (Individual developer experimentation)
```

## Alternatives Considered

| Option | Pros | Cons | Decision |
|--------|------|------|----------|
| Single account | Simple | No isolation, security blast radius too large | Rejected |
| Multi-account (no org) | Flexibility | No central governance, manual guardrails | Rejected |
| AWS Organizations + Control Tower | Central governance, automated vending | More complexity upfront | **Accepted** |

## Consequences

**Positive:**
- Security blast radius is contained to individual accounts
- Independent billing and cost visibility per account
- SCPs provide hard guardrails that cannot be overridden even by account admins
- Account vending automation reduces provisioning time from days to hours

**Negative:**
- Higher operational complexity for small teams
- Cross-account networking requires Transit Gateway (additional cost)
- IAM role management across accounts requires careful planning

## References

- [AWS Organizations Best Practices](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_best-practices.html)
- [AWS Security Reference Architecture](https://docs.aws.amazon.com/prescriptive-guidance/latest/security-reference-architecture/)
