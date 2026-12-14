#!/usr/bin/env sh
# Starts ENTITY Code Search. Optional: ./start.sh 9090  (use another port)
cd "$(dirname "$0")" || exit 1
if [ -n "$1" ]; then exec java -Xmx2g -jar codesearch.jar --server.port="$1"; fi
exec java -Xmx2g -jar codesearch.jar
