#!/usr/bin/env bash
# Rebuild skills/ and licenses/ from the pinned upstream commits.
# Do not edit skills/ by hand: put changes here, or the next run discards them.
# To update a source, change its commit below, run this, and review `git diff`.
set -euo pipefail

MATT_REF=688f28b1fffc493a91d0d92f4a41ec1a8a853194
SUPERPOWERS_REF=522986dabe61efd8bee711a6ffe30df679cf6195
CURSOR_REF=3f7f415a493a0d5d42c8a178469f0146e8e7f6a1

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/skills" "$tmp/licenses"

fetch() { # name url commit
  git init -q "$tmp/$1"
  git -C "$tmp/$1" fetch -q --depth 1 "$2" "$3"
  git -C "$tmp/$1" checkout -q FETCH_HEAD
}
add() { # source-dir [new-name]
  cp -R "$1" "$tmp/skills/${2:-$(basename "$1")}"
}

fetch matt https://github.com/mattpocock/skills "$MATT_REF"
fetch superpowers https://github.com/obra/superpowers "$SUPERPOWERS_REF"
fetch cursor https://github.com/cursor/plugins "$CURSOR_REF"

m=$tmp/matt/skills
for s in productivity/grill-me engineering/grill-with-docs engineering/to-spec engineering/to-tickets; do
  add "$m/$s"
done
# dependencies
for s in productivity/grilling engineering/domain-modeling engineering/setup-matt-pocock-skills; do
  add "$m/$s"
done

s=$tmp/superpowers/skills
for n in brainstorming writing-plans executing-plans test-driven-development \
         systematic-debugging requesting-code-review verification-before-completion \
         subagent-driven-development using-git-worktrees finishing-a-development-branch; do
  add "$s/$n"
  # Skills are installed without a plugin namespace here.
  find "$tmp/skills/$n" -type f -name '*.md' -exec sed -i 's/superpowers:\([a-z]\)/\1/g' {} +
done

p=$tmp/cursor/pstack/skills
add "$p/architect"
# `arena` is not vendored (it needs Cursor model routing), so drop the pointer to it.
sed -i '/\*\*arena\*\* skill/d' "$tmp/skills/architect/SKILL.md"
for n in model-the-domain boundary-discipline make-operations-idempotent; do
  add "$p/principle-$n" "$n"
  # pstack loads principles through its own router, which is not vendored,
  # so let the agent invoke them itself.
  sed -i -e "s/^name: principle-$n\$/name: $n/" -e '/^disable-model-invocation:/d' \
    "$tmp/skills/$n/SKILL.md"
done

cp "$tmp/matt/LICENSE" "$tmp/licenses/mattpocock-skills.txt"
cp "$tmp/superpowers/LICENSE" "$tmp/licenses/superpowers.txt"
cp "$tmp/cursor/pstack/LICENSE" "$tmp/licenses/pstack.txt"

rm -rf "$root/skills" "$root/licenses"
mv "$tmp/skills" "$tmp/licenses" "$root/"
echo "synced $(ls "$root/skills" | wc -l) skills"
