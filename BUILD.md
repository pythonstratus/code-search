# Building ENTITY Code Search from source (Phase 0)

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
      index/IndexService.java     full rebuild
      search/SearchService.java   edismax search, facets, highlight, "table X" questions
      search/GraphService.java    call chain, callers, graph walk
      search/MermaidService.java  graph -> Mermaid flowchart
      web/ApiController.java      /api/search /api/doc /api/callers /api/graph /api/mermaid /api/status /api/index
    src/main/resources/
      application.yml             defaults (port 8095, localhost only)
      solr-template/              solr.xml + core "code": schema.xml, solrconfig.xml, synonyms.txt, stopwords.txt
      static/                     index.html, app.js, app.css, diagram.html, vendor/
