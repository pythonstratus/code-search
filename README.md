# ENTITY Code Search (Phase 0)

Search entity-service code (Java classes, methods, API endpoints, SQL files) with facets,
call chains, "Who calls this?" and Mermaid diagrams. Runs on your machine only. No Solr server,
no admin console, no internet.

## Needs
- Java 17 or newer on the PATH (`java -version`)

## First run
1. Edit `config\application.yml`: set `codesearch.service.path` to your entity-service folder
   (the one with pom.xml). Change `server.port` if 8095 is taken.
2. Run `index.cmd` (first full index; takes about a minute).
3. Run `start.cmd`, then open http://localhost:8095

Another port without editing the file: `start.cmd 9090`

## Updating the index
- Press **Re-index** in the page, or run `index.cmd` (works while the app is running).
- Phase 0 always rebuilds everything. Incremental git-diff updates come in Phase 6.

## Sharing
Zip this whole folder (including `solr-home`) and give it to a teammate. They only change the
paths and port in `config\application.yml`. `solr-home` contains the indexed source code, so share
it the same way you would share the repo.

## Synonyms
`solr-home\code\conf\synonyms.txt` (created on first run). One line per group of words that mean
the same thing, e.g. `p99, priority 99`. Restart to apply. No re-index needed.

## Files
| | |
|---|---|
| codesearch.jar | the app (Spring Boot 3.5 + embedded Solr 8.11.3 + JavaParser + JSqlParser) |
| config/application.yml | port, source folders |
| solr-home/ | index and Solr config (created on first run) |
| start.cmd / index.cmd | Windows scripts (start.sh / index.sh for Linux/macOS) |

## Third-party in the jar
Solr/Lucene 8.11.3 (Apache-2.0), JavaParser 3.28.2 (Apache-2.0 / LGPL), JSqlParser 5.4
(Apache-2.0 / LGPL), mermaid 11.17.2 (MIT), svg-pan-zoom 3.6.2 (BSD-2-Clause).
