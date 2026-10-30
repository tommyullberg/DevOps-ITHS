# CI/CD and Deployment Automation

## Continuous Integration & Delivery

- Modular workflows using `workflow_call` allow reusable build, test, and deployment steps.
- Security is enhanced by authenticating to Azure using OpenID Connect (OIDC) federated credentials instead of long-lived secrets.

## Smoke Testing & Rollback

- Automated post-deployment verification runs through `scripts/health-check.sh`.
- If health checks fail, the pipeline halts to protect production.
- Fast rollbacks are achieved by re-running the latest successful pipeline run and using `git revert` on the repository branch.

## Path Filtering

- Changes exclusively affecting documentation (`docs/**`, `*.md`) are excluded from triggering deployments via `paths-ignore`.
