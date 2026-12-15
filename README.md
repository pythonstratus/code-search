# ENTITY Code Search

One search box over all three ENTITY codebases, with facets, call chains, "Who calls this?" and
diagrams. It runs on your own machine. There is no Solr server, no admin console, no internet and
no AI model.

| Codebase | What gets indexed |
|---|---|
| **entity-service** (Spring Boot / Java) | classes, methods, REST endpoints, native `.sql` files, inline SQL, which method calls which, which method runs which SQL file |
| **entity-ui** (Next.js / TypeScript) | pages (routes), components, functions, Redux thunks, API calls (axios/fetch), on-screen labels and pick-list values |
| **Legacy Pro*C** (alsentity-legacy, DIAL, and any other legacy repo you add) | every C function, `EXEC SQL` statements, dynamic SQL rebuilt from `ent_sprintf`/`entcpy`/`strcat`, cursors, called functions, curses screen text |

The three are **linked**. A search can follow a screen to the UI API call, to the Spring endpoint,
to the service method, to the SQL file, to the Oracle tables. From a legacy Pro*C function it can
jump to the new Java, SQL and UI code that use the same tables.

---

## Why we built this

We spend countless hours digging through code just to find out **where something lives and what
it touches**, before we can even start a fix. Every ticket starts the same way:

- **Legacy Pro*C.** Files run past 20,000 lines. SQL is built at run time in `char` buffers with
  `ent_sprintf`, table names hide in `#define` macros in `def/entity.h`, and the screen text is
  buried in curses widget code. Finding "which function updates ASSN for auto select" means reading
  thousands of lines.
- **Java.** One feature spreads over a controller, a service interface, a ServiceImpl, a repository,
  Domestic and Intl variants, and a native SQL file loaded by name. A text search finds the name, not
  the path between them.
- **Complex SQL.** Hundreds of lines with joins over EVIEW_MV, ENT, ASSN and others, in separate
  files under `resources/sql/`. Which screen runs which query is not written down anywhere.
- **UI.** A screen goes through pages, components, Redux slices, thunks and controller clients
  before it calls the backend, and the labels a business user sees are not the names in the code.

The case-assignment count bugs (EN-1866, EN-1870) are a good example: most of the time went into
tracing the screen, to the endpoint, to the SQL, to the tables, in both Domestic and Intl versions.
This tool does that tracing up front, once, at index time, so a search returns the answer with the
path already drawn.

---

## How it's different from VS Code search

VS Code search (Ctrl+Shift+F) finds **text**. Code Search finds **code and how it connects**.

| | VS Code search | ENTITY Code Search |
|---|---|---|
| What you search | one open folder, as plain text | service, UI and legacy Pro*C together, as code |
| What a hit is | a line of text | a method, endpoint, SQL file, page, component or C function |
| Word matching | exact text or a regex you write | splits `getPriority99Cases` into get / priority / 99 / cases, knows team terms (p99, HINF, EOM, RO), ignores word endings |
| Ranking | file order | best match first: names, endpoints and tables weigh more than comments |
| "Who calls this?" | search the name and read every hit | one click, real callers only |
| Screen to table | open 6 to 10 files by hand | shown on the result as a call chain |
| Tables a query uses | read the SQL | listed on every result, and a facet to filter by |
| Dynamic SQL in Pro*C | invisible: the table name is in a macro or a format string | rebuilt and indexed |
| Filters | file include/exclude globs | facets: type, layer, module, Domestic/Intl, source, table |
| Pictures | none | a diagram of the whole flow, exportable |
| Who can use it | developers with the repo open | developers, testers and BAs, in a browser |

**Use both.** VS Code is still the place to edit, and to find an exact string you already know.
Use Code Search to find *where to start* and *what a change will touch*, then open the file in VS
Code.

---

## Getting started

Needs Java 17 or newer (`java -version`). For UI indexing it also needs Node (`node -v`) and
`npm install` already run in entity-ui, because it uses entity-ui's own TypeScript, nothing extra.

1. Edit `config\application.yml` and set your folders (use forward slashes, even on Windows):

   ```yaml
   server:
     port: 8095
   codesearch:
     service:
       enabled: true
       path: C:/dev/entity-service          # the folder with pom.xml
     ui:
       enabled: true
       path: C:/dev/entity-ui               # the folder with package.json
     proc:
       enabled: true
       name: ENTITY
       path: C:/dev/alsentity-legacy/src/ENTITY
     legacy-repos:                          # more Pro*C repos, as many as you like
       - name: DIAL
         enabled: true
         path: C:/dev/DIAL
   ```

2. Run `index.cmd`. The first full index takes about a minute.
3. Run `start.cmd`, then open http://localhost:8095

To use another port without editing the file, run `start.cmd 9090`.

---

## How to search

Type a name, a few words, or a whole question, the way you'd ask a teammate. These all work:

| You want | Type | What you get |
|---|---|---|
| A feature by its business name | `priority 99` | the P99 page, thunk, API call, endpoint, service, SQL file |
| Where a screen label comes from | `TIN File Source` | the component that shows it, and the pick list behind it |
| A legacy function | `autoselect` or `getAUTOData` | the Pro*C function, its tables and dynamic SQL |
| Everything that reads or writes a table | `what uses table ASSN` | Java, SQL, UI and Pro*C that touch ASSN |
| A SQL file | `PendingCases` | the .sql file, its tables, and the Java that runs it |
| An endpoint | `/caseAssignment/priority99` | the Spring endpoint and every UI call to it |
| A team abbreviation | `p99`, `hinf`, `mdc`, `eom`, `ro` | expanded to the full term automatically |

### Asking questions

Full questions are read by the built-in question parser and turned into a search plus filters. A blue
**Understood** line above the results shows how your question was read.

| Ask | Read as |
|---|---|
| `who calls getPriority99Cases` / `where is getZips called` / `callers of PendingCases` | the list of callers, not a text search |
| `which screens call getPriority99Cases` | walks up the callers until it reaches screens |
| `which screens show priority 99 cases` | "priority 99 cases", only screens |
| `what's the endpoint for auto select` | "auto select", only API endpoints |
| `show me the intl priority 99 sql` | "priority 99", only SQL files, Intl only |
| `legacy functions that update ASSN` | only legacy Pro*C, uses table ASSN |
| `which java code reads EVIEW_MV` | only Java/SQL, uses table EVIEW_MV |
| `how does auto select work in the legacy code` | "auto select", only legacy Pro*C |

Words it understands as filters: **screen/page, component, endpoint/api/url, sql, legacy/Pro*C/C
function, java/backend, ui/frontend, Intl/international, domestic, repository, controller**,
**table X**, and a legacy repository's name (**DIAL**, or ENTITY typed in capitals), for example
`DIAL functions that update ENT`. A table name typed in capitals (ASSN, EVIEW_MV) ranks code that uses it higher.
Module names (for example "case assignment") rank that module higher.

If the reading is wrong, click **Search the exact words instead** on the Understood line. Short
searches like `TIN File Source` or `PendingCases` are always searched as typed.

**Autocomplete and "did you mean"**
- Start typing and a list drops down with matching **screens, endpoints, tables, SQL files, classes,
  methods, legacy functions, screen text and glossary terms**. It matches the start of any word part,
  so `pri` finds `getPriority99Cases`. Use the arrow keys and Enter, or click.
- If a word is misspelled and nothing (or almost nothing) is found, it searches the closest real name
  instead and says so: "Showing results for **priority 99**. Search for "prority 99" instead".

**Tips**
- For names, fewer words is better. For questions, start with who/what/which/where/show/find so
  the filler words are dropped.
- camelCase, snake_case and spaces all match: `priority99`, `priority_99` and `priority 99` find the same code.
- Use the facets on the left to narrow down: **Type, Layer, Module, Domestic/Intl, Repository
  (entity-service, entity-ui, ENTITY, DIAL), Usage (dead code), Source, Table**.
  Several values in one facet mean OR. Values in different facets mean AND.
- Matches are highlighted in the code snippet.

**How results are ranked**
1. An exact name match comes first, in any case (`getpriority99cases` finds `getPriority99Cases` on top).
2. Then the field weights: names, endpoint paths and screen text count more than comments and code.
3. Code that many places call ranks a little higher. Code nothing calls ranks lower.
4. In Business mode, screens, endpoints, SQL files and legacy functions rank above classes and helpers.

### Reading a result

Each result card shows:
- the **layer** (UI, API, Service, Repository, SQL, Legacy), the **type**, and Intl if it's international
- the **file path and line**
- the **call chain**, for example
  `Screen /case-assignment/query-reports/priority99 → getPriority99Cases → GET /api/caseAssignment/priority99 → CaseAssignmentServiceImpl.getPriority99 → Priority99.sql → ASSN, ENT, EVIEW_MV`
- the code snippet, screen labels and the tables it uses. **Click a table name** to see what breaks if that table changes.
- an **Unused** or **Maybe unused** tag when nothing calls it, with the reason

### Buttons on a result

| Button | What it does |
|---|---|
| **Show diagram ↗** | opens the flow as a diagram in a new window |
| **Open file** | shows the code right in the page |
| **Who calls this?** | lists every caller: UI calls of an endpoint, methods calling a method, C functions calling a C function |
| **Same tables in new code** (Pro*C only, ENTITY or DIAL) | lists the Java, SQL and UI code that uses the same tables as this legacy function. Useful when rewriting legacy logic, and for seeing where DIAL data shows up in the modernized Java |
| **Impact ↗** | opens the impact view: everything that can break if this changes, up to the screens |
| **What does this affect?** (Business mode) | the impact in one plain sentence, with the screens and endpoints by name |
| **Dead code** (top of page) | opens the dead code report |
| **Re-index** (top of page) | rebuilds the index from your folders |

### Developer and Business modes

- **Developer** (default) shows code snippets, signatures, labels and tables.
- **Business** hides the code and explains each result in plain sentences: what screen it's on,
  which data it reads (with what each table means, from the glossary), what text the user sees, the
  business terms that apply, and the notes from the code. Screens, endpoints, SQL and legacy
  functions come first. **What does this affect?** gives the impact in one sentence. Good for BAs and
  testers. Share a link that opens in this mode by adding `?mode=biz` to the URL.

### Team glossary

`config\glossary.txt` holds business terms, one per line:

    P99 | Priority 99 cases | Priority99, getPriority99Cases, priority99
    ASSN | Case assignment table | ASSN

- Searching `P99` also finds the code names, and a green box above the results says what P99 means.
- Business mode explains results with these terms, and tables with their meaning
  ("ASSN (Case assignment table)"). The impact view uses them too.
- The starter file is a guess from the code. Please correct the wording to the team's. Changes are
  picked up on the next search: no restart, no re-index.

### Impact view: "if I change this, what breaks?"

Click **Impact ↗** on any result, or click a table name. A window opens with:
- a diagram from what you're changing (orange) up through everything that calls it: SQL files and
  legacy functions that read a table, the Java that runs them, the endpoints, the UI code and the screens
- a summary on the right, for example "Changing table ASSN can affect 2 screens (Priority 99 Cases;
  Priority 99 Cases (International)), 2 API endpoints, 4 Java methods, 3 SQL files, 4 pieces of UI code
  and 4 legacy functions (ENTITY 4)."
- **Levels up** sets how far to walk up. Copy Mermaid and Download SVG/PNG work the same as in diagrams.

It works for tables, methods, endpoints, SQL files, legacy functions, whole classes and whole Pro*C files.

### Dead code report

**Dead code** at the top opens a report of Java methods, legacy C/Pro*C functions (ENTITY and DIAL)
and SQL files that nothing in the indexed code calls. Filter by confidence, repository and kind, and
**Download CSV** to open it in Excel. In search, the **Usage** facet shows the same items.
- **Unused**: no caller and no other mention found.
- **Maybe unused**: no direct caller, but the name appears somewhere: a call the tool couldn't trace,
  a method reference (`this::normalize`), a function pointer or menu table in C, a string.
  An endpoint no screen calls is also listed here, since other systems might call it.
- Never listed: endpoints' framework callbacks, `@Bean`, `@Scheduled`, `@PostConstruct`, listeners,
  overrides of library interfaces, simple getters/setters, `main`, and classes marked `@Configuration`.
- Always check before deleting: code can be called from batch scripts, makefiles, other systems or
  repos that aren't indexed.

### Diagrams

The diagram window draws the flow grouped by layer (UI, API, Service, Repository, SQL, DB tables,
Legacy).
- **Depth down** sets how many calls to follow. **Callers up** adds who calls it.
- Drag to move, scroll to zoom. Click any box to open its code.
- **Copy Mermaid** copies the diagram text for Confluence, Jira or a markdown file.
  **Download SVG / PNG** saves a picture.
- Large flows stop at 150 boxes, so lower the depth if a diagram gets crowded.

---

## The NLP work

There is no AI model, no internet and no data leaves the machine. The "understanding" comes from
our own question parser, search-engine language processing, code parsers and the links we compute when we
index. Here is what's in it today.

| Technique | What it does for you |
|---|---|
| **Question parsing** | Each word of a question is reduced to its root (`calls` → call, `screens` → screen, `updated` → update) and filler words are recognized. Rules on top of that turn "who calls X", "which screens...", "legacy...", "intl...", "table X" into callers lists and filters, and drop filler words so they don't block matches |
| **Index vocabulary** | table and module names are read from the index itself, so `ASSN` or "case assignment" in a question is recognized as a table or module, not just a word |
| **Identifier splitting** | `getPriority99Cases` is indexed as get, priority, 99, cases, so plain words find code names |
| **Team synonyms** | p99 = priority 99, HINF = high income non filer, MDC = million dollar, RO = revenue officer, EOM = end of month, CA = case assignment, and more. You can add your own (see below) |
| **Stemming** | `assignment`, `assignments` and `assigned` match the same words |
| **Stop words** | "show me the", "what is" and similar filler are ignored |
| **Weighted fields** | a hit in a name, endpoint path or table weighs more than a hit in a comment |
| **Real parsers** | JavaParser reads Java, JSqlParser reads SQL, the TypeScript compiler reads the UI. Calls, tables and endpoints come from the code's structure, not from guessing at text |
| **Cross-layer linking** | UI calls are matched to Spring endpoints, Java methods to the .sql files they load, interfaces to their Impl, C functions to the functions they call |
| **Dynamic SQL rebuild** | Pro*C SQL assembled with `ent_sprintf`/`entcpy`/`strcat` is put back together, with `#define` values filled in, so its tables can be found |
| **Highlighting** | shows why each result matched |

**About Stanford CoreNLP.** The app can also use Stanford CoreNLP 4.5.4 (adds part-of-speech
tagging) when it's built with `-Pcorenlp`. Our Nexus Firewall quarantines CoreNLP today (GPL v3), so
the standard build uses the built-in parser, which needs no extra libraries. In our tests both give
the same results on the questions above. The status bar at the bottom of the page says which one is
running.

### Planned next
- More question patterns as the team finds questions it reads wrong. Send the question and what you
  expected.
- Incremental indexing from git changes, plus "changed in the last 7 days" and Jira ticket facets.

### What it can't do
- It doesn't run the code. Values that are only known at run time (a table name read from a
  variable, for example) can't be seen.
- It finds code; it doesn't explain business rules it can't see in the code or its comments.
- Dynamic SQL tables in Pro*C are a best guess, so check the code before relying on them.

---

## How this speeds up our work

| Task | Before | With Code Search |
|---|---|---|
| Find where a screen's data comes from | trace page → slice → controller client → endpoint → service → SQL by hand | one search; the chain is on the result |
| Impact of changing a table or method | grep each repo, read every SQL file, trace callers by hand | click the table or **Impact ↗**: the diagram and the list of screens |
| Find dead code to clean up | nobody does it | **Dead code** report, CSV for the team |
| Understand a legacy Pro*C function | scroll through 20k-line files, decode macros | the function, its tables and its rebuilt SQL in one card |
| Rewrite legacy logic in Java | guess where the new code is | **Same tables in new code** |
| Explain a flow to a BA or tester | draw it by hand | Business mode, or send a diagram |
| Onboard a new developer | weeks of reading | search and click through the diagrams |

---

## Good to know

- **After upgrading to a new version, run `index.cmd` once.** New features (dead code, ranking) need
  fields that only a fresh index has.
- **Localhost only.** It listens on 127.0.0.1, so nobody else on the network can reach it.
- **Updating the index.** Press **Re-index** in the page, or run `index.cmd` (it works while the app
  is running). For now every run rebuilds everything, which takes about a minute.
- **Same file or function name in two legacy repos.** Each repo is kept apart. Names from extra
  repos carry the repo in front, for example `DIAL:dial_load.pc#getZips`. A C call is matched to a
  function in the same repo first.
- **One index at a time.** Only one copy of the app can use a `solr-home` folder. If `index.cmd`
  says the index is locked, use Re-index in the running app instead.
- **Sharing.** Zip the whole folder, including `solr-home`, and give it to a teammate. They only
  change the folders and port in `config\application.yml`. `solr-home` contains indexed source code,
  so share it the way you'd share the repo.
- **Adding synonyms.** Edit `solr-home\code\conf\synonyms.txt` (created on first run). One line per
  group of words that mean the same thing, for example `p99, priority 99`. Picked up on the next
  search; no restart and no re-index needed.
- **A link is missing?** Links come from what the parsers can see. A URL or SQL file name built at
  run time won't be linked. Tell us the example and we'll add the pattern.

---

## Files

| | |
|---|---|
| codesearch.jar | the app (Spring Boot 3.5 + embedded Solr 8.11.3 + JavaParser + JSqlParser) |
| config/application.yml | port and source folders |
| solr-home/ | index and Solr config (created on first run) |
| start.cmd / index.cmd | Windows scripts (start.sh / index.sh for Linux/macOS) |

## Third-party in the jar

Solr/Lucene 8.11.3 (Apache-2.0), Spring Boot 3.5.14 (Apache-2.0), JavaParser 3.28.2
(Apache-2.0 / LGPL), JSqlParser 5.4 (Apache-2.0 / LGPL), mermaid 11.17.2 (MIT),
svg-pan-zoom 3.6.2 (BSD-2-Clause). The UI indexer uses the TypeScript compiler from entity-ui's own
node_modules.
