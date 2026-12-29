#!/usr/bin/env bash
# Export all n8n workflows to workflows/<workflow_name>.json (snake_case file names).
#
# n8n's own `export:workflow --separate` names files by workflow ID. This script renames
# them by workflow name, so git and the file browser show something readable.
# Import is unaffected: n8n reads the ID from inside each file, not from its file name.
#
# Usage: ./scripts/export-workflows.sh   (n8n must be running; needs jq on the host)
set -euo pipefail
shopt -s nullglob

cd "$(dirname "$0")/.."
tmp_dir="workflows/.export_tmp"
trap 'rm -rf "$tmp_dir"' EXIT

command -v jq >/dev/null || { echo "jq is required on the host." >&2; exit 1; }

rm -rf "$tmp_dir"
mkdir -p "$tmp_dir"
docker compose exec -T n8n \
  n8n export:workflow --all --separate --pretty --output=/workflows/.export_tmp/

exported=("$tmp_dir"/*.json)
# Guard: never wipe workflows/ because of an empty export (e.g. connected to a fresh instance).
if [ "${#exported[@]}" -eq 0 ]; then
  echo "Export produced no files. workflows/ left unchanged." >&2
  exit 1
fi

# Work out every target name first, and stop on collisions before touching workflows/.
declare -A target
for f in "${exported[@]}"; do
  slug=$(jq -r '.name' "$f" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/_/g; s/^_+|_+$//g')
  if [ -z "$slug" ]; then
    echo "Workflow in $f has no usable name." >&2
    exit 1
  fi
  if [ -n "${target[$slug]:-}" ]; then
    echo "Two workflows map to $slug.json. Rename one of them in n8n, then rerun." >&2
    exit 1
  fi
  target[$slug]=$f
done

# Replace the previous export completely, so renamed or deleted workflows leave no stale files.
find workflows -maxdepth 1 -name '*.json' -delete
for slug in "${!target[@]}"; do
  # Drop the owner block: it holds the n8n user's name and email.
  jq 'del(.shared)' "${target[$slug]}" > "workflows/$slug.json"
  echo "exported: workflows/$slug.json"
done
