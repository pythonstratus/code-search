# EN-1676 part 2 - Query Results must keep priority order (FINAL)

## Cause
1. UI (CaseQueryResult.tsx): with no user "Sort by", L1536-1541 re-sorts rows with defaultSortColumns = caseAssignedRODate desc.
2. Backend (QueryBuildUtil.getSortString): with no user "Sort by" it returns "", so the SQL has no ORDER BY at all.
Legacy (ent_query.c runCB L951, module G) always orders by ARANK, MODELRANK desc.
EVIEW_MV has ARANK (e.g. '99e'), MODELRANK, TIN - verified in TOAD.

## 1. Backend - CaseViewService.buildQbInvViewSql (L1580-1582)
```java
if (!forExport) {
    // EN-1676: legacy ent_query.c (module G) always ends with ARANK, MODELRANK desc
    String userSort = QueryBuildUtil.getSortString(vcMetas, queryName);
    String legacyOrder = "ARANK, MODELRANK DESC, TIN";
    tmpSql.append(userSort.isEmpty() ? " ORDER BY " + legacyOrder : userSort + ", " + legacyOrder);
}
```
Check the logged "SQL Query" runs in TOAD (the ORDER BY must be able to see ARANK/MODELRANK/TIN at that level).

## 2. UI - CaseQueryResult.tsx (one place for every optionsValue branch)
After `const pathname = usePathname();` (L70):
```ts
// EN-1676: Case Assignment results keep the server order (ARANK, MODELRANK desc, TIN)
const isCaseAssignment = pathname.includes("case-assignment");
```
L1536-1541:
```ts
let sortedData = tableData;
if (sortColumnsObject.length !== 0) {
    sortedData = multisortTable(tableData as CaseViewDataType[], sortColumnsObject);
} else if (!isCaseAssignment) {
    sortedData = multisortTable(tableData as CaseViewDataType[], defaultSortColumns);
}
setTableData(sortedData);
```
Header highlight (so Date-Assigned RO no longer looks sorted) - L81, L1529, L1548:
```ts
useState<string[]>(isCaseAssignment ? [] : ["caseAssignedRODate"])   // L81
setSortColumnSelectedClassValues(isCaseAssignment ? [] : defaultSortColumnNames);  // L1529 and L1548
```
Queries and Reports-Queries screens are unchanged.

## Test
Case Assignment > Create Query (domestic + intl), the 7-row 99a query: order must match legacy
(4191 o-12 03/12/26, 4191 o-12 07/07/26, 4139 A-12 3.79M, 4139 A-12 1.83M, 4139 A-12 1.61M, 4134 A-12 2.04M, 4139 C-12).
Picking a "Sort by" still sorts by that column. Export CSV unchanged.
