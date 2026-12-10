# DevOps-utveckling - IT-Högskolan

This repository contains the practical coursework, pipeline configurations, automation scripts, and documentation for the DevOps course at IT-Högskolan.

The project revolves around integrating and operating **Waypoint**, a Node.js/Express link shortener service, while building automated pipelines, infrastructure as code, containerization, and monitoring.

Course Info: [DevOps-utveckling](https://www.iths.se/utbildningar/devops-utveckling/)

## Reports & Documentation

- [Runbook](docs/runbook.md)
- [Incident report](docs/incident-report.md)

---

## Course Curriculum & Modules

- **Module 01: DevOps as a Way of Working (DevOps som arbetssätt)**
  Foundations of DevOps culture, value streams, fast feedback loops, and deployment analysis.

- **Module 02: Version Control (Versionshantering)**
  Branching strategies, Conventional Commits standard, pre-commit validation hooks, and Semantic Versioning (SemVer).

- **Module 03: Continuous Integration (Kontinuerlig integration)**
  Automated testing, linting via ShellCheck, and GitHub Actions CI pipeline integration.

- **Module 04: Azure App Service**
  Integrating Waypoint, developing persistent health check validation scripts, and deploying applications to Azure App Service using Azure CLI.

- **Module 05: CI/CD to Azure (CI/CD till Azure)**
  Automated deployment pipelines and continuous delivery to cloud environments.

- **Module 06: Bicep**
  Infrastructure as Code (IaC) using Microsoft Azure Bicep templates for repeatable resource deployments.

- **Module 07: Containers (Containrar)**
  Containerizing applications with Docker, building container images, and running containers locally.

- **Module 08: Observability (Observerbarhet)**
  Monitoring, log streaming, metrics collection, and application diagnostics in production.

- **Module 09: Container Apps**
  Deploying containerized workloads to Azure Container Apps and serverless container platforms.

- **Module 10: Security (Säkerhet)**
  Vulnerability scanning, dependency audits, secrets management, and security best practices in CI/CD.

- **Module 11: Incident Management (Incidenthantering)**
  Handling production incidents, rollbacks, post-mortem analysis, and maintaining service reliability.

- **Module 12: Continuous Improvement & Final Presentation (Förbättring och redovisning)**
  Finalizing the operational runbook, pipeline optimizations, and course project assessment.

---

## Technologies & Tools

- **Version Control & Collaboration:** Git, GitHub, Git Hooks, Conventional Commits, Semantic Versioning (SemVer)
- **CI/CD & Automation:** GitHub Actions, Bash scripting, ShellCheck
- **Cloud & Infrastructure:** Microsoft Azure, Azure CLI, Azure App Service, Azure Container Apps, Bicep (IaC)
- **Containers:** Docker, Dockerfile, Container Registries
- **Runtime & Web Stack:** Node.js, Express, npm, SQLite
- **Security & Quality:** Dependency auditing (npm audit), vulnerability scanning, secrets management
- **Observability:** Application logging, log streaming (Azure CLI tail), health checks, metrics, diagnostic monitoring
