@echo off
REM Rebuilds the index from the folders in config\application.yml.
REM If Code Search is running, it asks the running app to re-index (search keeps working).
cd /d "%~dp0"
set PORT_ARG=
if not "%~1"=="" set PORT_ARG=--server.port=%~1
java -Xmx2g -jar codesearch.jar --index %PORT_ARG%
