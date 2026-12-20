#!/usr/bin/env bash
# Runs every command listed in scripts/evidence-commands.txt (one per line) and stores the
# output under evidence/<date>/ with 12-digit AWS account IDs masked.
# The command list is committed to Git, so never put secrets in it.
set -euo pipefail

DIR="evidence/$(date +%F)"
LIST="scripts/evidence-commands.txt"
mkdir -p "$DIR"

{
  echo "date:   $(date -Is)"
  echo "commit: $(git rev-parse --short HEAD 2>/dev/null || echo 'n/a')"
} > "$DIR/00-run-info.txt"

n=1
while IFS= read -r cmd; do
  [[ -z "$cmd" || "$cmd" == \#* ]] && continue
  out="$DIR/$(printf '%02d' "$n")-command.txt"
  {
    echo "\$ $cmd"
    bash -c "$cmd" 2>&1 || echo "(exit code $?)"
  } | sed -E 's/[0-9]{12}/<ACCOUNT_ID>/g' > "$out"
  n=$((n + 1))
done < "$LIST"

echo "Saved evidence to $DIR. Review it for secrets before committing."
