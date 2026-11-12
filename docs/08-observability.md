# Observability

## Architecture

Platform logs from Azure App Service are streamed to an Azure Log Analytics workspace using an Azure Monitor diagnostic setting (`to-workspace`). This approach captures incoming HTTP requests, response status codes, and request durations without requiring code changes or application-level agent libraries.

## Log Analysis with KQL

Ingested logs are queried using Kusto Query Language (KQL). Traffic volume and server health are tracked by excluding Kudu deployment traffic (`.scm.`) and counting requests:

```kusto
AppServiceHTTPLogs
| where TimeGenerated > ago(1h)
| where CsHost !contains ".scm."
| summarize requests = count()
```

## Actionable Alerting

Alerting is implemented as code in Bicep using `Microsoft.Insights/scheduledQueryRules` and `Microsoft.Insights/actionGroups`:

- Action Group: Sends notification emails to the verified recipient specified in the `ALERT_EMAIL` repository variable.
- Alert Rule: The `high-error-rate` scheduled query rule evaluates `AppServiceHTTPLogs` every 5 minutes.
- Threshold: Triggers when server errors (`ScStatus >= 500`) exceed 5 occurrences within a 5-minute window.
- Severity: Severity 2 (Warning).

## Verification

The alerting setup was verified end-to-end by injecting an invalid `SQL_CONNECTION_STRING`, causing the application to return HTTP 503. The alert rule detected the threshold violation and dispatched an email notification (`Fired:Sev2 Azure Monitor Alert high-error-rate`), confirming functioning detection and alerting.
