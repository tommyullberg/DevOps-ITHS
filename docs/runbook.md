# Runbook

Operational guide for deploying, verifying, monitoring, and rolling back **Waypoint** on Azure Container Apps.

Related documentation: [Incident report](incident-report.md)

## System Overview

- **Application:** Waypoint (Node.js/Express link shortener, `src/app.js`, port `8080`, health endpoint `/health`).
- **Azure Resource Group:** `TommyUllberg`
- **Container Registry (ACR):** `crwaypointtommyullberg`
- **Container App:** `ca-waypoint-tommyullberg` (environment `cae-waypoint-tommyullberg`)
- **Application URL:** `https://ca-waypoint-tommyullberg.delightfulsky-979cf58e.swedencentral.azurecontainerapps.io`
- **Log Analytics Workspace:** `log-waypoint-tommyullberg`
- **Infrastructure as Code:** `infra/main-container-apps.bicep` and `infra/container-apps.bicepparam`
- **Deployment Pipeline:** `.github/workflows/deploy-container-app-pipeline.yml`

## Architecture & Design Decisions

Why the pipeline and environment are configured this way, and what each choice protects against:

- **Reusable CI gate (`build-test-pipeline.yml`):** Runs ShellCheck on `scripts/*.sh`, `npm ci`, and `npm test` on every pull request and before every deploy. Protects against syntax bugs in automation scripts and broken application code reaching Azure.
- **Pipeline concurrency (`cancel-in-progress: false`):** Queues overlapping deploys on `main` instead of running them in parallel or cancelling an active Bicep deployment. Protects against race conditions and half-applied infrastructure updates.
- **Documentation `paths-ignore` (`**.md`, `docs/**`):** Skips cloud deployment when only Markdown files change. Protects against unnecessary image rebuilds and avoidable deployment risk.
- **OIDC federated login & split least-privilege identities:** GitHub Actions authenticates with OIDC (`azure/login@v3`, no static passwords or keys stored in GitHub). Access is split between `id-waypoint-pipeline-tommyullberg` (`Contributor` on `TommyUllberg` + `AcrPush` on ACR) and `id-waypoint-tommyullberg` (`AcrPull` only). Protects against credential leaks and prevents the pipeline from escalating privileges or assigning Azure roles.
- **Commit-SHA image tags & `activeRevisionsMode: 'Multiple'`:** Every image is tagged with its Git short SHA (`waypoint:<short-sha>`) instead of `latest`, and previous revisions are kept active in Container Apps. Protects against untraceable images and enables instant traffic-shift rollbacks in seconds without rebuilding.
- **Two-stage post-deploy smoke test:** Runs `scripts/health-check.sh` (verifying HTTP `200` and exact `github.sha` on `/health`) followed by `scripts/smoke-test-links.sh` (verifying `POST /links` -> `201`, `GET /links/:code` -> `200`, and `GET /:code` -> `302`). Protects against green pipelines hiding a stale revision or a broken core link workflow.
- **Known storage limitation:** Without `SQL_CONNECTION_STRING`, Waypoint uses local SQLite (`waypoint.db`) inside the container's ephemeral filesystem, and `minReplicas: 0` scales idle containers to zero. Any new revision, rollback, or scale-to-zero resets stored links (see [Incident report](incident-report.md)). An external database is required before real production traffic.

## Prerequisites & Bootstrap

Required tools: `git`, `az` (Azure CLI), and `gh` (GitHub CLI).

Required GitHub repository configuration:

- **Secrets:** `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`
- **Variables:** `AZURE_RESOURCE_GROUP` (`TommyUllberg`), `ALERT_EMAIL`

If the Azure resource group was cleaned up (keeping only the managed identities), recreate ACR and assign roles once before running the pipeline (the pipeline identity is intentionally not allowed to assign roles):

```bash
RESOURCE_GROUP="TommyUllberg"
REGISTRY_NAME="crwaypointtommyullberg"

az acr create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$REGISTRY_NAME" \
  --sku Basic \
  --admin-enabled false

REGISTRY_ID=$(az acr show --resource-group "$RESOURCE_GROUP" --name "$REGISTRY_NAME" --query id -o tsv)
PIPELINE_PRINCIPAL=$(az identity show --resource-group "$RESOURCE_GROUP" --name id-waypoint-pipeline-tommyullberg --query principalId -o tsv)
PULL_PRINCIPAL=$(az identity show --resource-group "$RESOURCE_GROUP" --name id-waypoint-tommyullberg --query principalId -o tsv)

az role assignment create --assignee-object-id "$PIPELINE_PRINCIPAL" --assignee-principal-type ServicePrincipal --role AcrPush --scope "$REGISTRY_ID"
az role assignment create --assignee-object-id "$PULL_PRINCIPAL" --assignee-principal-type ServicePrincipal --role AcrPull --scope "$REGISTRY_ID"
```

## How to Deploy

### Automatic deployment (standard)

Every push or merged pull request to `main` (outside `**.md` and `docs/**`) automatically triggers `Deploy Container App Pipeline` with zero manual commands:

1. Runs `Build and Test` (ShellCheck + `npm ci` + `npm test`).
2. Builds and pushes `crwaypointtommyullberg.azurecr.io/waypoint:<short-sha>`.
3. Deploys `infra/main-container-apps.bicep` with `infra/container-apps.bicepparam`.
4. Runs `scripts/health-check.sh` and `scripts/smoke-test-links.sh` against the new revision FQDN.

Verified zero-touch production deployments in GitHub Actions:

- Run `44499040565` (`feat: report version 1.1.0`) — green in `2m26s`
- Run `47321565153` (`chore: report version 1.1.1`) — green in `~2m`
- Run `47326070665` (`feat: add functional link smoke test to container app pipeline`) — green in `2m13s`

### Manual deployment

To trigger a deployment manually from `main`:

```bash
gh workflow run deploy-container-app-pipeline.yml
gh run watch "$(gh run list --workflow deploy-container-app-pipeline.yml --limit 1 --json databaseId --jq '.[0].databaseId')"
```

## How to Roll Back

### Option 1: Instant traffic shift between active revisions (seconds, no rebuild)

List active revisions:

```bash
az containerapp revision list \
  --resource-group TommyUllberg \
  --name ca-waypoint-tommyullberg \
  --query "[].{name:name, active:properties.active, traffic:properties.trafficWeight, image:properties.template.containers[0].image}" \
  --output table
```

Shift 100% of traffic back to the previous healthy revision:

```bash
az containerapp ingress traffic set \
  --resource-group TommyUllberg \
  --name ca-waypoint-tommyullberg \
  --revision-weight <previous-revision>=100 <bad-revision>=0
```

### Option 2: Roll back to a previous container image tag

If only one revision exists, deploy a known-good image tag directly from ACR:

```bash
az containerapp update \
  --resource-group TommyUllberg \
  --name ca-waypoint-tommyullberg \
  --image crwaypointtommyullberg.azurecr.io/waypoint:<previous-short-sha>
```

### Sync Git after mitigating

After stopping user impact, revert the bad commit on `main` (`git revert <sha> && git push`) so the next pipeline run does not re-deploy the faulty version.

### Verified Rollback Evidence

1. **Instant traffic-shift rollback (Module 09):** After splitting traffic 50/50 between `ca-waypoint-tommyullberg--0000001` (`version 1.0.0`) and `ca-waypoint-tommyullberg--0000002` (`version 1.1.0`), shifting weights to `100/0` restored `version 1.0.0` immediately (`20/20` requests to `/health` returned `"version": "1.0.0"`).
2. **Image rollback (Module 11, 2026-12-04):** Rolled back from `version 1.1.1` (`8346801`) to `crwaypointtommyullberg.azurecr.io/waypoint:1699174` (`version 1.1.0`). Completed in 36 seconds (`12:08:17` to `12:08:53`):

```text
TIME START ROLLBACK: 2026-12-04 12:08:17
ROLLBACK_REVISION: ca-waypoint-tommyullberg--0000002
Checking https://ca-waypoint-tommyullberg.delightfulsky-979cf58e.swedencentral.azurecontainerapps.io/health
The answer must contain: 1699174
OK: the app answered 200 on attempt 4.
TIME AFTER ROLLBACK: 2026-12-04 12:08:53
{
  "status": "healthy",
  "version": "1.1.0",
  "commit": "1699174766139f32490b391d13626c62b83d876a"
}
```

## Logs, Monitoring & Troubleshooting

### Container application logs (CLI)

Read recent stdout/stderr logs directly from the running Container App:

```bash
az containerapp logs show \
  --resource-group TommyUllberg \
  --name ca-waypoint-tommyullberg \
  --tail 50 \
  --format text
```

Example log output confirming startup and request logging:

```text
2026-12-04T11:08:40.6259532Z stdout F Waypoint is using Sqlite (waypoint.db)
2026-12-04T11:08:40.6318963Z stdout F Waypoint is listening on http://localhost:8080
2026-12-04T11:08:50.4069681Z stdout F GET /health 200
```

### Log Analytics & Alerts (Azure Portal)

- **Workspace:** `log-waypoint-tommyullberg` in resource group `TommyUllberg`.
- **Tables:** `ContainerAppConsoleLogs_CL` (app stdout/stderr), `ContainerAppSystemLogs_CL` (revision/image pull errors), and `AppServiceHTTPLogs` (App Service track).
- **Alert rule:** `high-error-rate` (`infra/modules/alerts.bicep`) notifies `ALERT_EMAIL` via `ag-waypoint-tommyullberg` when `5xx` responses exceed `5` in a 5-minute window.

### GitHub Actions logs

```bash
gh run list --limit 10
gh run view <run-id> --log-failed
```

### Manual health and functional check

```bash
CA_URL="https://$(az containerapp show --resource-group TommyUllberg --name ca-waypoint-tommyullberg --query properties.configuration.ingress.fqdn -o tsv)"
./scripts/health-check.sh "$CA_URL/health"
./scripts/smoke-test-links.sh "$CA_URL"
```

## Last tested

2026-12-04: deployed automatically via `Deploy Container App Pipeline` (run `47326070665`), verified with `scripts/health-check.sh` and `scripts/smoke-test-links.sh`, and verified rollback to revision `ca-waypoint-tommyullberg--0000002` in 36 seconds.

## Cleanup

To stop Azure costs while keeping the three managed identities (`id-waypoint-pipeline-tommyullberg`, `id-waypoint-tommyullberg`, `id-rg-lock`):

```bash
az containerapp delete --resource-group TommyUllberg --name ca-waypoint-tommyullberg --yes
az containerapp env delete --resource-group TommyUllberg --name cae-waypoint-tommyullberg --yes
az acr delete --resource-group TommyUllberg --name crwaypointtommyullberg --yes
az monitor scheduled-query delete --resource-group TommyUllberg --name high-error-rate --yes
az monitor action-group delete --resource-group TommyUllberg --name ag-waypoint-tommyullberg
az monitor log-analytics workspace delete --resource-group TommyUllberg --workspace-name log-waypoint-tommyullberg --yes
```
