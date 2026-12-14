#!/usr/bin/env sh
# Rebuilds the index from the folders in config/application.yml.
cd "$(dirname "$0")" || exit 1
if [ -n "$1" ]; then exec java -Xmx2g -jar codesearch.jar --index --server.port="$1"; fi
exec java -Xmx2g -jar codesearch.jar --index
