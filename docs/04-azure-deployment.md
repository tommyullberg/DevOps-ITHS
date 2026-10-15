# Azure deployment

## What I deployed
- Application: Waypoint (Node.js link shortener service)
- Subscription: DevOps-utveckling
- Resource Group: Assigned per student (pre-provisioned, not created manually)
- App Service Plan: Linux, Basic B1 tier (scheduled to be created during Friday session)
- Web App: Node 24 LTS runtime (scheduled to be created during Friday session)
- Deployment mechanism: Prepared using Node.js local setup, git archive packaging, and az webapp deploy with SCM_DO_BUILD_DURING_DEPLOYMENT=true

## What I saw in the log
- Local startup output:
  Waypoint is using Sqlite (waypoint.db)
  Waypoint is listening on http://localhost:3000
- Health check verification:
  Checking http://localhost:3000/health
  At most 10 attempts, 5 seconds apart
  OK: the app answered 200 on attempt 1.
- Meaning:
  The application starts correctly in the local environment, the database initializes properly, and the health check script successfully verifies HTTP 200 status.
