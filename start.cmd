@echo off
REM Starts ENTITY Code Search. Optional: start.cmd 9090  (use another port)
cd /d "%~dp0"
set PORT_ARG=
if not "%~1"=="" set PORT_ARG=--server.port=%~1
java -Xmx2g -jar codesearch.jar %PORT_ARG%
