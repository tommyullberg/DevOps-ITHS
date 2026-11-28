# Container Apps

## Architecture

The Waypoint application is deployed to Azure Container Apps using Bicep templates (`infra/main-container-apps.bicep`, `infra/container-apps.bicepparam`, `infra/modules/container-app.bicep`, and `infra/modules/pull-identity.bicep`). Container images are built and pushed to Azure Container Registry (`crwaypointtommyullberg`) and deployed automatically on push via `.github/workflows/deploy-container-app-pipeline.yml`.

## Identities and Least Privilege

Access to the container registry is split across two separate managed identities following the principle of least privilege:

- **Pipeline identity (`id-waypoint-pipeline-tommyullberg`):** Used by GitHub Actions to build and push images. Assigned `AcrPush` on the registry in addition to `Contributor` on the resource group.
- **Pull identity (`id-waypoint-tommyullberg`):** A user-assigned managed identity attached to the Container App so replicas can pull images on startup. Assigned only `AcrPull` on the registry.
- Role assignments are granted manually rather than by the pipeline, since the pipeline's `Contributor` role is intentionally prevented from assigning roles.

## Revisions and Traffic Splitting

The Container App is configured with `activeRevisionsMode: 'Multiple'`, which preserves previous revisions when a new version is deployed. This enables gradual rollouts by splitting incoming HTTP traffic across revisions using `az containerapp ingress traffic set`, as well as instant rollbacks without rebuilding or re-running the pipeline.

## Verification

1. **New revision:** Updated the reported version in `src/app.js` from `1.0.0` to `1.1.0` (`feat: report version 1.1.0`). The pipeline built and deployed a new revision (`ca-waypoint-tommyullberg--0000002`) alongside the existing revision (`ca-waypoint-tommyullberg--0000001`).
2. **Traffic splitting (50/50):** Configured ingress traffic weights to 50% on both revisions. Sending 20 requests to `/health` confirmed responses from both versions (`15` from `1.0.0` and `5` from `1.1.0`).
3. **Rollback (100/0):** Shifted 100% of traffic back to the previous revision and 0% to the new revision. Sending 20 requests to `/health` returned `20` responses with `"version": "1.0.0"`, confirming immediate rollback.
