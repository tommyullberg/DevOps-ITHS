# DevOps analysis of Almqvist Logistik AB Freight Booking System

## 1. The flow

The system is a freight booking application managed by a team of nine people. A change begins at a bi-weekly planning meeting where it is approved. A developer then writes the code, creates a pull request, and waits for a manual review. After the review is completed and merged, the developer manually builds the package. The package is deployed to a shared test environment where it waits in queue before undergoing manual testing. Approved builds wait for a fixed monthly release window, where they are manually deployed during the evening by two people.

## 2. Value stream map

| Step | Processing Time | Waiting Time | Right First Time |
| :--- | :--- | :--- | :--- |
| Coding | 3 days (24h) | 0 days | 100% |
| PR Review | 20 mins (0.33h) | 4 days (32h) | 100% |
| Manual Build | 45 mins (0.75h) | 0 days | 100% |
| Testing | 2 days (16h) | 3 days (24h) | 60% |
| Deployment | 4 hours | ~14 days (112h)* | 75% |

**Total lead time:** ~26.6 days (213 hours)
**Share of value-adding time:** ~21% (45 hours processing / 213 hours total)
*(Note: Waiting time for deployment is estimated at 14 days, assuming an average mid-month completion waiting for the last Thursday of the month).*

## 3. The three longest waits

### Waiting for the monthly release window

**How long it is:** Estimated 14 days on average.
**Why it exists:** Deployments are a manual, multi-hour process done in the evening, making them too expensive and risky to do frequently.
**What it costs:** Massive delay in delivering value to the customer, and it forces changes into large batches which increases the risk of deployment failure.

### Waiting for PR Review

**How long it is:** 4 days.
**Why it exists:** Reviews are likely not prioritized by the team, causing code to sit idle until someone finds the time to spend the required 20 minutes.
**What it costs:** High context-switching cost for the developer who has to return to old code 4 days later, and it significantly slows down the delivery pipeline.

### Waiting for the Test Environment

**How long it is:** 3 days.
**Why it exists:** There is only one shared test environment, which gets blocked by previous releases being tested.
**What it costs:** Testers are blocked from doing their work, feedback to the developers is delayed by almost a week (wait + test time), making it harder to fix the 40% of changes that fail.

## 4. DORA metrics for this flow

* **Deployment Frequency:** Once a month (the last Thursday of the month).
* **Lead Time for Changes:** ~26.6 days (Estimated based on the Value Stream Map calculation from coding start to deployment).
* **Change Failure Rate:** 25% (1 in 4 releases requires an action/fix the following day).
* **Time to Restore Service:** 6 hours (Rollbacks are done manually and take 6 hours).

## 5. Assessment against the quality criteria

1. **Automated Build:** *Not met.* The build is created manually by a developer, taking 45 minutes.
2. **Automated Testing:** *Not met.* Testing takes 2 days and requires manual execution in a shared environment.
3. **Automated Deployment:** *Not met.* Deployments take 4 hours, require two people, and are done manually in the evening.
4. **On-Demand Environments:** *Not met.* The test environment is shared and blocked by previous releases for 3 days.
5. **Small Batch Sizes:** *Not met.* Relying on a monthly release window forces the team to bundle many changes into large, risky releases.
6. **Fast Feedback Loops:** *Not met.* A developer has to wait at least 7 days (4 days PR + 3 days env wait) to find out if their code passes review and testing.
7. **Low Change Failure Rate:** *Not met.* A 25% deployment failure rate and a 40% test failure rate show low reliability in the process.
8. **Fast Recovery:** *Not met.* A 6-hour manual rollback process means high downtime when things go wrong.

## 6. What I would change first, and why

**Implement an automated Continuous Integration (CI) pipeline for builds and testing.**
*Why:* Section 2 shows that testing has a 40% failure rate, which sends changes all the way back to the start. Because developers currently wait 4 days for a review and another 3 days just to access the test environment, a failed test creates a massive, expensive feedback loop. By automating the 45-minute manual build and running automated tests on every Pull Request, developers would get feedback in minutes rather than weeks. This would eliminate the 3-day wait for the test environment, drastically reduce the 40% failure rate before code is ever merged, and significantly lower the current ~26.6-day lead time.
