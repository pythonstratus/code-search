# EN-1676 - Priority alpha ordering (Domestic + Intl) - FINAL fix

## Root cause (confirmed from code)
Legacy ent_assn_gmmain.pc L665-671: ORDER BY ARANK, MODELRANK desc, TIN.
Modern CaseAssignmentService.getHighMediumPriorityData:
1. MODELRANK is in the SQL ORDER BY but never read into Java.
2. Rows go into TreeSet<>(PRIORITY_ORDER). PRIORITY_ORDER (L59-67) = band desc, alphaSuffix, rank, tin, tinFileSource.
   A TreeSet treats "compare == 0" as a duplicate and drops it -> two cases with the same TIN + file source + priority
   (e.g. different TIN type) collapse into one. Likely the 1262 vs 1264 gap.
3. Then the list is re-sorted (method L50) by rank, alphaRisk, balanceDue ASC, taxpayerName -> within 99c the smallest balance
   comes first instead of the highest MODELRANK.

## Change 1 - SQL (7 files in src/main/resources/sql/ro-queue)
QueuePriorityCaseDataIntl, PriorityCaseDataIntl, QueuePriorityCaseDataAssnPart1, QueuePriorityCaseDataAssnPart2,
PriorityCaseDataAssnPart1, PriorityCaseDataAssnPart2, QueuePriorityCaseDataSelectedAssnPart1.
Add to the SELECT list (same table/alias the file's ORDER BY uses for MODELRANK):
```sql
       MODELRANK AS model_rank,
```
If a file has no MODELRANK in it, tell me before adding anything.

## Change 2 - PriorityCaseData.java
```java
private BigDecimal modelRank;   // EN-1676: legacy MODELRANK, tie-breaker inside a priority alpha
```
import java.math.BigDecimal;

## Change 3 - CaseAssignmentService.queryPriorityCaseData RowMapper (~L671)
```java
pcd.setModelRank(rs.getBigDecimal("model_rank"));
```

## Change 4 - CaseAssignmentService.PRIORITY_ORDER (L59-67): replace with
```java
/**
 * EN-1676: legacy GM order (ent_assn_gmmain.pc): ARANK, MODELRANK desc, TIN.
 * Also the TreeSet duplicate key: tinType added so two different cases with the same TIN number are not merged.
 */
private static final Comparator<PriorityCaseData> PRIORITY_ORDER =
        Comparator.comparing(PriorityCaseData::getRank, Comparator.nullsLast(Comparator.<Integer>naturalOrder()))
                .thenComparing(CaseAssignmentService::alphaSuffix)
                .thenComparing(PriorityCaseData::getModelRank,
                        Comparator.nullsFirst(Comparator.<BigDecimal>reverseOrder()))   // Oracle DESC puts NULLs first
                .thenComparing(PriorityCaseData::getTin, Comparator.nullsLast(Comparator.<Long>naturalOrder()))
                .thenComparing(PriorityCaseData::getTinType, Comparator.nullsLast(Comparator.<Integer>naturalOrder()))
                .thenComparing(PriorityCaseData::getTinFileSource, Comparator.nullsLast(Comparator.<String>naturalOrder()));
```
Keep alphaSuffix() as is. band() is no longer used: delete it (or leave it; it is private).
(alphaSuffix lower-cases nothing; if priority_alpha can come back as "99C" vs "99c", wrap with .toLowerCase().)

## Change 5 - getHighMediumPriorityData: remove the second sort
Replace (method L48-50):
```java
List<PriorityCaseData> resultList = new ArrayList<>(resultSet);
// just sort them
resultList = resultList.stream().sorted(Comparator.comparing(PriorityCaseData::getRank, ...getAlphaRisk...getBalanceDue...getTaxpayerName...)).collect(Collectors.toList());
```
with:
```java
// EN-1676: resultSet is already in legacy order (PRIORITY_ORDER); do not re-sort by balance
List<PriorityCaseData> resultList = new ArrayList<>(resultSet);
```
Everything after (zip filter, switch filter, Queue filter, limit) uses stream().filter/limit, which keeps order. No change.

## After deploy
/refresh-views-cache (top-cases-/priority-cases- keys). Auto-select already skips cache.

## Verify - RO group 250545, ROID 25054517
- High Priority 99c zips in legacy order: 75165, 76227, 75042, 75022, 75201, 75225, 75115
- Count 1264 (was 1262)
- Repeat: Intl, Top 200, Priority 99, HINF, 941, MD
- If count goes ABOVE legacy: the same case came back from two SQLs with different MODELRANK/null -> tell me.
- If 99c order still differs: run QueuePriorityCaseDataAssnPart1 in TOAD for that group and compare MODELRANK.
