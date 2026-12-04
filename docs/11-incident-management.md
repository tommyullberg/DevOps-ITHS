# Incident Management

## Incident Lifecycle

Incident response follows four ordered phases:

1. **Detect:** Notice that users are affected through monitoring, alerts, or verification checks.
2. **Mitigate:** Stop or reduce user impact quickly (for example via rollback or traffic shift) without waiting to understand the full root cause.
3. **Fix:** Remove the underlying root cause in code, configuration, or infrastructure.
4. **Learn:** Write a blameless post-mortem focused on what in the system allowed the failure to happen and what concrete changes prevent recurrence.

Time to restore service (DORA metric) is the time from detection to mitigation, which is why fast, tested rollbacks matter even before root cause analysis is complete.

## Hypothesis-Driven Troubleshooting

Rather than guessing or making blind changes, each potential cause is treated as a hypothesis tested against evidence from logs or measurements:

- Form a hypothesis.
- Run a targeted test or inspect logs.
- Rule out or confirm the hypothesis based on the observed result.

AI tools can accelerate brainstorming possible causes, but every AI suggestion is treated as an unverified hypothesis until confirmed by the system's own logs and commits (and secrets or PII are never shared with AI tools).

## Summary of Module 11 Work

- Executed a controlled incident on `ca-waypoint-tommyullberg` where a green deployment (`version 1.1.1`, run `47321565153`) left `/health` returning `200 OK` while previously stored links returned `404 Not Found`.
- Ruled out a code regression via rollback to `waypoint:1699174` (Hypothesis A) and confirmed ephemeral local SQLite storage (`waypoint.db`) via container logs and idle scale-to-zero (Hypothesis B).
- Implemented and verified a functional link smoke test (`scripts/smoke-test-links.sh`) in `.github/workflows/deploy-container-app-pipeline.yml` (run `47326070665`), expanding post-deploy verification from `1` endpoint (`/health`) to `4` endpoints (`/health`, `POST /links`, `GET /links/:code`, `GET /:code`).
- Documented the full timeline, evidence, ruled-out explanations, measured improvement, and AI evaluation in [Incident report](incident-report.md).
