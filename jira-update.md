**EN-1676 – Fix ready for Dev testing: case ordering within a priority alpha (Domestic + Intl)**

**Problem**
Modern ENTITY did not list cases in the same order as legacy within a priority alpha (e.g. 99c), and the Query Results grid was sorted by Date-Assigned RO (newest first) instead of by priority. High Priority also showed 1262 records vs 1264 in legacy.

**Legacy rule** (ent_assn_gmmain.pc, ent_query.c module G): ORDER BY ARANK, MODELRANK desc, TIN.

**Part 1 – High Priority / Top / P99 / HINF / 941 / MD lists (entity-service)**
- Root cause: CaseAssignmentService.getHighMediumPriorityData never read MODELRANK, merged rows through a TreeSet whose comparator dropped distinct cases with the same TIN + file source + priority, then re-sorted by balance due ascending.
- Fix:
  - Added `MODELRANK AS model_rank` to the 7 ro-queue SQLs (QueuePriorityCaseDataAssnPart1/Part2, QueuePriorityCaseDataSelectedAssnPart1, PriorityCaseDataAssnPart1/Part2, QueuePriorityCaseDataIntl, PriorityCaseDataIntl).
  - PriorityCaseData: new `modelRank` field, mapped in the RowMapper.
  - PRIORITY_ORDER now = rank, priority alpha, MODELRANK desc, TIN, TIN type, file source (legacy order; distinct cases are no longer merged).
  - Removed the balance-based re-sort.

**Part 2 – Case Assignment Query Results grid (entity-service + entity-ui)**
- Root cause: with no user "Sort by", the backend SQL had no ORDER BY, and the UI re-sorted the rows by Date-Assigned RO desc.
- Fix:
  - entity-service CaseViewService.buildQbInvViewSql: grid SQL now ends with `ARANK, MODELRANK DESC, TIN` (after the user's Sort By, if any). CSV export unchanged.
  - entity-ui CaseQueryResult.tsx: on Case Assignment pages (domestic + intl) the grid keeps the server order; the user's "Sort by" still works. Queries and Reports-Queries screens unchanged.

**How to test (Dev)**
1. After deploy, refresh the views cache (/refresh-views-cache).
2. Group 250545 / ROID 25054517, High Priority: 99c zips in legacy order (75165, 76227, 75042, 75022, 75201, 75225, 75115); record count matches legacy (1264).
3. Case Assignment > Create Query, the 99a query from the ticket: order matches legacy (4191 o-12 03/12/26, 4191 o-12 07/07/26, 4139 A-12 rows by model rank, 4134 A-12, 4139 C-12).
4. Repeat 2–3 for International; spot-check Top 200, Priority 99, HINF, Egregious 941, Million Dollar.
5. Query Results: choosing a "Sort by" column still sorts by that column; CSV export still works.
6. Regression: Views > Query results (Queries / Reports-Queries) still default to Date-Assigned RO.

**Branches / PRs**: bugfix/EN-1676-priority-alpha-ordering in entity-service and entity-ui → dev.
