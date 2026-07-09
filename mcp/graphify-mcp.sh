#!/usr/bin/env bash
# Graphify MCP stdio server - conditional start
# Only activates when the current project has graphify-out/graph.json
set -euo pipefail

GRAPH_JSON="${PWD}/graphify-out/graph.json"

if [ -f "$GRAPH_JSON" ]; then
  exec python3 -m graphify.serve "$GRAPH_JSON"
else
  # Silent exit - no graph.json in this project
  exit 0
fi
