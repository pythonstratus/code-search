Subject: ENTITY Daily Job (ics-etl-batch-daily) did not run on Dec 16: cause, the 15-minute interval, and next steps

Hi Eddie,

Here is what happened with the Daily Job this morning, answers to your questions, and what we can do going forward. The detailed documentation is attached.

**Short version**
- The 2:00 AM daily ETL job did not start on Wednesday, Dec 16. A platform issue at the TCC/Memphis data center shortly after 1:30 AM most likely kept OpenShift from starting it on time.
- Our configuration then skipped that run on purpose rather than starting it at an unplanned time. That setting was added after the September incident.
- We ran the job manually today and it completed successfully at 10:45 AM ET. No data was lost, but the daily load was late.
- Going forward we can't prevent a data center outage, but we can **find out within minutes instead of hours** and **let the job recover by itself after a short outage**. Details below.

**1. What happened**
- The daily job (ics-etl-batch-daily) runs at 2:00 AM ET, Tuesday to Saturday.
- On Dec 16 the jobs before it ran normally: the 1:30 AM archive job and the 15-minute bucket download job.
- At 2:00 AM, no job was created. The CronJob's record confirms the last scheduled run was Tuesday, Dec 15 at 2:00 AM.

<Insert screenshots / links here: CronJob YAML status (lastScheduleTime / lastSuccessfulTime)>

**2. Why it was skipped (the 30-second setting)**
- Each scheduled job has a "starting deadline" of 30 seconds. If OpenShift cannot start the job by 2:00:30 AM, it skips that run and waits for the next scheduled time. It does not start the job late on its own.
- We added this in September. Before then, when the platform recovered from an outage, it started every missed job at once and at random times, which caused the problems we saw then. The setting stopped that, and leaves us in control of when a missed job runs.
- On Dec 16 the setting worked as designed. The trade-off is that a missed run needs someone to notice it and start it.

<Insert screenshots / links here: deploy-template.yml showing startingDeadlineSeconds: 30>

**3. The 15-minute interval (your question)**
There are two separate things, and neither one re-starts a skipped daily job:
- **Bucket download every 15 minutes:** a separate job (eftu-entity-download-from-bucket) runs every 15 minutes to copy incoming files from the bucket into the shared storage the ETL reads from. It ran normally all night on Dec 16.
- **Waiting for files every 5 minutes:** once the daily job **has started**, if its input files are not there yet, it checks again every 5 minutes until they arrive. <Insert the maximum wait time, if there is one>
- **Why neither helped:** both only matter after the daily job starts. On Dec 16 the daily job was never started, so there was nothing to retry. There is no "try again every 15 minutes" for the 2:00 AM start itself. This is the gap the steps in section 5 close.

**4. Questions you may have**

*Could this happen to other jobs?*
Yes. All 12 active scheduled jobs use the same setup, so any job scheduled during a platform outage could be skipped the same way. The full list with schedules is in the attached document, section 5.

*Why didn't anyone know until the morning?*
There is no alert today when a scheduled job is skipped. A skipped run leaves no failed job behind, so nothing shows up as an error. We noticed it when the data was missing. Section 5 below fixes this.

*Why not remove the 30-second setting?*
Then we would be back to the September behavior: after an outage, every missed job starts at once and at random times, possibly out of order. A skipped job that we start on purpose is safer than jobs starting unpredictably.

*Was any data lost?*
No. The input files stayed in storage and the manual run processed them. The daily load finished at 10:45 AM instead of early morning. <Confirm any downstream impact on users or reports>

*Was it our code or the platform?*
The platform. Our job and configuration did what they are set up to do. We are asking ECP to confirm what happened at TCC/Memphis after 1:30 AM. <Insert ECP incident number or confirmation>

**5. What we can do**
We can't stop a data center outage, and adding more checks won't prevent one. What we can control is how fast we know and how fast we recover:

| # | Action | What it gives us | Owner |
|---|---|---|---|
| 1 | **Alert on a missed or late run.** If the daily job has not started by 2:15 AM or not finished by <time>, notify the team. | We know in minutes, not at 9 AM. | ECP / DEV team <confirm> |
| 2 | **Longer start window for the daily job only** (for example 30 to 60 minutes instead of 30 seconds). | A short blip like Dec 16 recovers by itself. A long outage is still skipped, so no September-style pile-up. | DEV team (deploy-template change) |
| 3 | **Runbook for a missed job.** Who checks, how to start it manually, who to notify. | Same response every time, by anyone on the team. Steps are already in the attached document, section 6. | DEV team |
| 4 | **ECP notification.** Ask ECP to tell us when there is a platform event during our batch window (1:00 to 3:00 AM). | We hear about outages directly instead of discovering them. | ECP |

We recommend doing 1 and 2 together: the job fixes itself after a short outage, and we are told right away if it still doesn't run. <Confirm recommendation and target date>

**6. Current status**
- Daily job ran manually today and completed at 10:45 AM ET.
- We will watch the next scheduled run, Thursday, Dec 17 at 2:00 AM, and confirm it to you.

**Attached documentation**
1. List of all 31 CronJobs with schedule, status (active or suspended) and starting deadline
2. How Jobs are created from CronJobs, and how to run a missed job manually
3. The deploy template (deploy-template.yml in EOPS/ecp-entityetl-batch-config) and how schedule changes are made

<Insert screenshots / links here>

Happy to walk through this on a call, with Chinmaya and Ranjita if helpful.

Thanks,
Santosh
