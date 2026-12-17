
**entity-service** (PowerShell, from the repo folder):
```powershell
cd "C:\Users\szcsb\OneDrive - Internal Revenue Service\Documents\projects\entity-service"
git checkout dev
git pull
git checkout -b bugfix/EN-1676-priority-alpha-ordering
git status
git add src/main/resources/sql/ro-queue/ src/main/java/
git status
git commit -m "EN-1676: Match legacy ordering within priority alpha (ARANK, MODELRANK desc, TIN)" -m "- Select MODELRANK in ro-queue priority SQLs; map to PriorityCaseData.modelRank" -m "- PRIORITY_ORDER uses rank, alpha, modelRank desc, TIN, TIN type, file source; drop balance re-sort" -m "- Query Results grid SQL defaults to ORDER BY ARANK, MODELRANK DESC, TIN"
git push -u origin bugfix/EN-1676-priority-alpha-ordering
```

**entity-ui:**
```powershell
cd "C:\Users\szcsb\OneDrive - Internal Revenue Service\Documents\projects\entity-ui\entity-ui"
git checkout dev
git pull
git checkout -b bugfix/EN-1676-priority-alpha-ordering
git add src/app/components/QueryBuilder/QueryBuilderResultPages/CaseQueryResult.tsx
git commit -m "EN-1676: Case Assignment Query Results keep server priority order" -m "No default Date-Assigned RO sort on case-assignment pages; user Sort By unchanged"
git push -u origin bugfix/EN-1676-priority-alpha-ordering
```

**Before you commit:**
- Your edits are already sitting in your working copy, and `git checkout -b` carries them onto the new branch. Don't run `git checkout dev` / `git pull` first if dev has moved and the pull would conflict. In that case, just run `checkout -b` from where you are.
- Check `git status` before `git add`. Earlier screenshots showed other modified files from other tickets, like `tableUtils.ts`, `GroupSummaryQueryResults.tsx`, `million-dollar/page.tsx` and the untracked AView SQLs. Stage only the EN-1676 files. If `src/main/java/` would pull in unrelated changes, list the files one by one instead: `PriorityCaseData.java`, `CaseAssignmentService.java`, `CaseViewService.java`.

**Create the PRs:** after the push, git prints a "Create a pull request" link. You can also open these directly:
- `https://github.enterprise.irs.gov/AD/entity-service/compare/dev...bugfix/EN-1676-priority-alpha-ordering`
- entity-ui: the same `/compare/dev...bugfix/EN-1676-priority-alpha-ordering` path on its repo

Title both PRs **"EN-1676: Match legacy ordering within priority alpha"**, and paste the JIRA notes as the description. Merge the service PR first, because the UI change depends on the new server-side ORDER BY.
