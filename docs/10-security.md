# Security

## Secrets Management

The deployment pipeline authenticates to Azure using OpenID Connect (OIDC) federated credentials rather than passwords or long-lived secrets. Running `gh secret list` confirms that only three identifiers are stored in GitHub (`AZURE_CLIENT_ID`, `AZURE_SUBSCRIPTION_ID`, and `AZURE_TENANT_ID`). These identifiers do not grant access on their own, as Azure only accepts tokens issued for runs from this repository on the `main` branch.

## Repository History Audit

The full Git history was audited using both automated and manual checks:

- **Gitleaks:** Ran `ghcr.io/gitleaks/gitleaks:v8.30.1` via Docker against the repository history. All `51` commits were scanned with `no leaks found`.
- **Manual search:** Ran `git log --all -p` piped through `grep` for `password=` and credential-embedded URLs (`user:password@host`). The only matches were harmless `<password>` placeholders in `WAYPOINT.md` and a source code comment.

## Incident Response for Leaked Secrets

Any secret committed to Git history is considered compromised, even if removed in a later commit, because Git retains full history and existing clones remain outside our control. If a leak occurs:

1. **Rotate immediately:** Replace the secret at the source so the exposed value no longer grants access.
2. **Investigate exposure:** Determine who had access to the value and for how long.
3. **Document the incident:** Record what happened, even if no unauthorized use is detected.

## Least Privilege

Verifying role assignments for the pipeline identity (`id-waypoint-pipeline-tommyullberg`) using `az role assignment list --all` confirmed that it holds only the `Contributor` role scoped to the `TommyUllberg` resource group. No roles are assigned at the subscription level, and the pipeline identity cannot assign roles to other identities.
