# Building ENTITY Code Search from source

## Build
Requires Java 17+ and Maven pointing at your Nexus (same settings.xml as entity-service).

    mvn clean package -DskipTests

Output:
- `target/entity-codesearch.zip`: the one-folder app to unzip and share
- `target/entity-codesearch/entity-codesearch/`: the same folder, unzipped

## Libraries it pulls from Nexus
| Library | Version | Why |
|---|---|---|
| spring-boot-starter-parent / -web | 3.5.14 | same as entity-service |
| org.apache.solr:solr-core | 8.11.3 | embedded search engine |
| org.eclipse.jetty* | 9.4.53.v20231009 | pinned: Solr 8 needs Jetty 9.4, Boot 3.5 would pull Jetty 12 |
| com.github.javaparser:javaparser-core | 3.28.2 | Java parsing |
| com.github.jsqlparser:jsqlparser | 5.4 | SQL table extraction |

Nothing else. Stanford CoreNLP is **not** part of the normal build (see below).

### Optional: Stanford CoreNLP (`-Pcorenlp`)
Our Nexus Firewall quarantines `edu.stanford.nlp:stanford-corenlp:4.5.4` (403 "Requested item is
quarantined", license and security policy; it is GPL v3). So the normal build leaves it out and the
app uses its own built-in question parser. All the question features work without it.

If CoreNLP is ever released in Nexus (through the firewall waiver process, not around it), build with

    mvn clean package -DskipTests -Pcorenlp

That needs `stanford-corenlp:4.5.4` and `stanford-corenlp:4.5.4:models` (classifier `models`).
Only the English POS tagger (13 MB) is copied out of the 470 MB models jar. If only the main jar is
released, add `-DskipNlpModels` and point `codesearch.nlp.pos-model` at a tagger file. The status bar
says which parser is running: "questions: CoreNLP" or "questions: built-in parser".

If the build says an artifact is missing, send me the exact name and version from the error.
The likeliest gaps are Solr's own transitive jars (e.g. jetty 9.4.53, calcite, metrics) if Nexus
has never served them.

The page's JavaScript is plain files in `src/main/resources/static` (no npm build).
`static/vendor/mermaid.min.js` (11.17.2, MIT) and `svg-pan-zoom.min.js` (3.6.2, BSD-2) are bundled
copies. You can swap them for the same files from your Nexus npm proxy:
`node_modules/mermaid/dist/mermaid.min.js`, `node_modules/svg-pan-zoom/dist/svg-pan-zoom.min.js`.

## Project layout
    pom.xml
    dist/                         start/index scripts, config/application.yml, README.md, assembly.xml
    src/main/java/gov/entity/codesearch/
      CodeSearchApp.java          main; --index mode; hands re-index to a running instance
      config/SolrConfig.java      embedded Solr (EmbeddedSolrServer), creates solr-home on first run
      config/CodeSearchProperties.java
      index/JavaExtractor.java    classes, methods, endpoints, calls, injected collaborators
      index/SqlExtractor.java     .sql files -> tables
      index/SqlTables.java        JSqlParser + regex fallback
      index/Linker.java           method -> .sql file -> tables, used_by
      index/UiExtractor.java      runs tools/ts-extract.js (Node + entity-ui's typescript)
      index/ProcExtractor.java    Pro*C/C: function scanner, EXEC SQL, dynamic SQL, labels
      index/DeadCodeAnalyzer.java unused / maybe unused methods, C functions, SQL files; fan_in for ranking
      index/SummaryBuilder.java   plain-English auto summary per item, from index facts (no LLM)
      notes/TeamNotes.java        team descriptions in config/notes.txt; applied at index time and live on save
      index/IndexService.java     full rebuild
      nlp/NlpEngine.java          question words + roots; uses CoreNLP by reflection only in a -Pcorenlp build
      nlp/BasicLemmatizer.java    built-in word roots (calls -> call, updated -> update), no library
      nlp/QueryUnderstanding.java question -> search words, filters, boosts, "who calls X"
      search/SearchService.java   edismax search, facets, highlight, callers questions
      search/Synonyms.java        expands team synonyms (synonyms.txt) and glossary terms
      search/Glossary.java        config/glossary.txt: business term | meaning | code names
      search/Vocabulary.java      autocomplete and "did you mean" (in memory, rebuilt after each index)
      search/ImpactService.java   "what breaks if this changes": walks callers up to the screens
      web/InsightController.java  /api/suggest /api/impact /api/deadcode(.csv) /api/glossary
      web/NotesController.java    POST /api/notes (JSON only) and GET /api/notes
      search/GraphService.java    call chain, callers, graph walk
      search/MermaidService.java  graph -> Mermaid flowchart
      web/ApiController.java      /api/search /api/doc /api/callers /api/graph /api/mermaid /api/status /api/index
    src/main/resources/
      application.yml             defaults (port 8095, localhost only)
      tools/ts-extract.js         TypeScript/TSX extractor: pages, components, thunks, API calls, labels
      solr-template/              solr.xml + core "code": schema.xml, solrconfig.xml, synonyms.txt, stopwords.txt
      static/                     index.html, app.js, app.css, diagram.html (also impact view), deadcode.html, notes.html, vendor/
