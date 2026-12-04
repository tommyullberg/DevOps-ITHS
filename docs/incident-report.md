# Incident report

Incident: Stored short links lost after deploying a new Container App revision (and on scale-to-zero) while `/health` and the deployment pipeline stayed green.

## Timeline

All times are in CET (UTC+1) on 2026-12-04.

- `11:54:40` — Baseline verified on `ca-waypoint-tommyullberg` running `waypoint:1699174` (`version 1.1.0`): `GET /health` returned `200 OK`, canary link `s21SfQ` (`https://example.com`) created (`201`) and verified (`200 OK`).
- `11:56`–`12:04` — Change deployed: updated `/health` version string from `1.1.0` to `1.1.1` in `src/app.js` (commit `8346801`, `chore: report version 1.1.1`). `Deploy Container App Pipeline` (run `47321565153`) built, pushed, deployed, and passed the `/health` smoke test with green status.
- `12:05` — Users affected: the new Container App revision started with an empty local filesystem, making all previously created links return `404 Not Found`. No alert fired because `/health` returned `200` and no `5xx` errors occurred.
- `12:05:53` — Incident detected during verification: `GET /health` returned `200 OK` (`version 1.1.1`, commit `8346801155b72400d8330ad22d281dad6f099d12`), while `GET /links/s21SfQ` returned `404 Not Found`. A new link `Ggrvep` (`https://example.org`) created at `12:05:54` returned `200 OK`.
- `12:08:17` — Attempted mitigation and Hypothesis A test: rolled back `ca-waypoint-tommyullberg` to `crwaypointtommyullberg.azurecr.io/waypoint:1699174` (revision `ca-waypoint-tommyullberg--0000002`).
- `12:08:53` — Rollback finished in 36 seconds (`GET /health` returned `200 OK` with `version 1.1.0`), but both `s21SfQ` and `Ggrvep` returned `404 Not Found`. Hypothesis A was ruled out.
- `12:11:26` — Inspected container logs via `az containerapp logs show` and confirmed Waypoint was using local SQLite (`waypoint.db`). Created link `mKe96j` (`https://example.net`, `200 OK`) to test Hypothesis B under idle scale-to-zero.
- `12:20:02` — Confirmed `0` active replicas on `ca-waypoint-tommyullberg--0000002` after scale-to-zero.
- `12:20:23` — `GET /links/mKe96j` woke a fresh container and returned `404 Not Found`, confirming Hypothesis B.
- `12:32` — Restored Azure to `main` and deployed the functional link smoke test (`scripts/smoke-test-links.sh`) via `Deploy Container App Pipeline` (run `47326070665`).

## Cause

Deploying a new Container App revision (and later scaling to zero replicas) replaced the running container with a fresh container instance.

What in the system let this happen:

- `infra/modules/container-app.bicep` does not configure an external database (`SQL_CONNECTION_STRING`), so Waypoint falls back to a local SQLite file (`waypoint.db`) inside the container's ephemeral filesystem.
- `infra/modules/container-app.bicep` sets `minReplicas: 0`, so any idle period scales the app to zero and discards the container filesystem, wiping all stored links even without a deployment.
- The post-deploy smoke test only checked `GET /health` (`200 OK`), and the Azure Monitor alert (`high-error-rate`) only triggers on `5xx` responses. Missing links return `404`, so both the pipeline and monitoring remained green.

Log lines and measurements from `az containerapp logs show` on `ca-waypoint-tommyullberg--0000002`:

```text
2026-12-04T11:08:40.6259532Z stdout F Waypoint is using Sqlite (waypoint.db)
2026-12-04T11:08:40.6318963Z stdout F Waypoint is listening on http://localhost:8080
2026-12-04T11:08:50.4069681Z stdout F GET /health 200
2026-12-04T11:08:52.5279689Z stdout F GET /links/s21SfQ 404
2026-12-04T11:08:53.6518132Z stdout F GET /links/Ggrvep 404
```

After scale-to-zero (`REPLICAS: 0` at `12:20:02`), requesting `GET /links/mKe96j` at `12:20:23` returned `HTTP/1.1 404 Not Found` (`{"error": "not found"}`), proving that container restarts alone erase the SQLite database.

## Explanations ruled out

- **Hypothesis A: The code change in `1.1.1` (commit `8346801`) broke link storage or lookup.**
  - *How tested:* Rolled back `ca-waypoint-tommyullberg` to the previous known-good image (`crwaypointtommyullberg.azurecr.io/waypoint:1699174`, revision `ca-waypoint-tommyullberg--0000002`) and requested both the pre-deploy link (`s21SfQ`) and the link created during the incident (`Ggrvep`).
  - *Result:* Both `s21SfQ` and `Ggrvep` returned `404 Not Found`. Rolling back did not restore the original link and also wiped the link created during the incident, ruling out a code regression.
- **Hypothesis C (AI suggestion): A backward-incompatible database schema migration or changed Express route caused the `404` responses.**
  - *How tested:* Checked commit `8346801` (only changed the `/health` version string from `1.1.0` to `1.1.1`) and inspected startup logs (`Waypoint is using Sqlite (waypoint.db)`).
  - *Result:* No database migrations, external database, or route changes were part of the deployment, ruling out schema drift and routing changes.
- **Confirmed — Hypothesis B: Data is stored in the container's ephemeral local filesystem (`waypoint.db`).**
  - *How tested:* Created link `mKe96j` (`200 OK`), left the app idle until `az containerapp replica list` reported `0` replicas, and queried `GET /links/mKe96j` without deploying any code.
  - *Result:* `GET /links/mKe96j` returned `404 Not Found`, confirming ephemeral container storage as the root cause.

## What I am doing about it

- **Add functional post-deploy smoke testing:** Created `scripts/smoke-test-links.sh` and added it to `.github/workflows/deploy-container-app-pipeline.yml` so every deployment verifies `POST /links` (`201`), `GET /links/:code` (`200`), and `GET /:code` (`302`) in addition to `GET /health`. *Status: Done (verified in run `47326070665`).*
- **Document the ephemeral storage limitation and rollback impact:** Add an explicit note in `docs/runbook.md` explaining that local SQLite data does not survive new revisions or scale-to-zero, and that rolling back also starts a fresh container. *Status: Planned for Module 12 (`docs/runbook.md`).*
- **Move link storage to an external database before production use:** Provision a managed external database (such as Azure SQL Database configured via `SQL_CONNECTION_STRING`) so link data is decoupled from container lifecycles. *Status: Planned before any real production workload (intentionally not provisioned in the course environment to stay within the student Azure budget).*

## Improvement, measured

- **Change implemented:** Added `scripts/smoke-test-links.sh` and wired it into the `Run the Smoke Test` step in `.github/workflows/deploy-container-app-pipeline.yml` right after `scripts/health-check.sh`.
- **Before:** Post-deploy verification checked `1` endpoint (`GET /health`) and `0` of `3` core user endpoints (`POST /links`, `GET /links/:code`, `GET /:code`). A broken link workflow still produced a green pipeline (`0` functional checks executed).
- **After:** Post-deploy verification checks `4` endpoints (`GET /health`, `POST /links` returning `201`, `GET /links/:code` returning `200`, and `GET /:code` returning `302`), verifying `3` of `3` core user endpoints automatically on every deployment (verified locally against `ca-waypoint-tommyullberg` and in GitHub Actions run `47326070665`).

## AI support

- **What I asked:** In a fresh ChatGPT session, I described the symptoms without mentioning SQLite or local storage — green deployment in Azure Container Apps, `/health` returning `200`, new links working, pre-deploy links returning `404`, and both old and new links returning `404` after rolling back to the previous image — and asked for 3 possible causes and how to test each one.
- **What helped:** ChatGPT accurately pointed out that a green deployment and `/health` returning `200` do not prove existing links can be retrieved, recommended checking container startup logs and revision configuration without printing secrets, and listed local filesystem storage as one of the sub-items under cause #2.
- **What it got wrong:** It ranked a backward-incompatible database schema migration (with PostgreSQL queries) as its #1 highest-priority cause, even though Waypoint has no migrations or PostgreSQL database. It also proposed changed Express routes or middleware as cause #3, which did not fit because no route code changed and rolling back still returned `404` for newly created links. It treated ephemeral container storage as a minor sub-bullet under "configuration changed" rather than recognizing that every new Container App revision or scale-to-zero restart starts a fresh container filesystem. Every AI hypothesis had to be checked against our actual container logs and commits.
