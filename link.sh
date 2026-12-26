#!/usr/bin/env bash
# Symlink every skill in this repo into the consuming project.
# Safe to re-run: run it again after updating the submodule.
#
# Usage: link.sh [SKILLS_DIR]   (default: <superproject>/.claude/skills)
set -euo pipefail

src=$(cd "$(dirname "$0")" && pwd -P)/skills
dest=${1:-}
if [ -z "$dest" ]; then
  project=$(git -C "$src/.." rev-parse --show-superproject-working-tree)
  [ -n "$project" ] || { echo "not inside a submodule; pass SKILLS_DIR" >&2; exit 2; }
  dest=$project/.claude/skills
fi
mkdir -p "$dest"
dest=$(cd "$dest" && pwd -P)

# Remove links to skills that no longer exist here.
for link in "$dest"/*; do
  [ -L "$link" ] && [ ! -e "$link" ] || continue
  case $(realpath -m "$link") in "$src"/*) rm "$link"; echo "removed ${link##*/}" ;; esac
done

for skill in "$src"/*/; do
  skill=${skill%/}
  link=$dest/${skill##*/}
  # A project's own skill of the same name wins.
  if [ -e "$link" ] || [ -L "$link" ]; then
    [ "$(realpath -m "$link")" = "$skill" ] && continue
    echo "skipped ${skill##*/}: $link already exists" >&2
    continue
  fi
  ln -s "$(realpath --relative-to="$dest" "$skill")" "$link"
  echo "linked ${skill##*/}"
done
