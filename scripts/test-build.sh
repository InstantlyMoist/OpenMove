#!/bin/sh
# Publish the current branch as a test build that chosen people can install from the tablet:
#   Settings > Data & about > About > Try a test build..., then type <name>.
# Normally CI does this by itself: pushing a branch named fix/..., feat/... or test/... publishes its test build
# (see .github/workflows/build.yml). This script does the same from this machine, for any branch.
#   scripts/test-build.sh [name]            build, package, push the branch, publish pre-release "test-<name>"
#                                           (name defaults to the branch, e.g. fix/pen-older-versions)
#   scripts/test-build.sh <name> --delete   take the test build down again
# A test build is a GitHub pre-release, so it never shows up as the normal update. Its version reads
# "<VERSION>-<name>"; Check for updates on a test build offers the normal release again ("Back to ...").
# Needs: gh (logged in), the cross-build setup of rmshell/build.sh, and the other binaries already built.
set -e
cd "$(dirname "$0")/.."
NAME=$(printf '%s' "${1:-$(git rev-parse --abbrev-ref HEAD)}" | tr 'A-Z' 'a-z' | sed 's/[^a-z0-9._-]\{1,\}/-/g; s/^-//; s/-$//')
[ -n "$NAME" ] || { echo "usage: scripts/test-build.sh <name> [--delete]"; exit 1; }
TAG=test-$NAME
if [ "$2" = "--delete" ]; then
  gh release delete "$TAG" --yes --cleanup-tag
  echo "test build $NAME removed"; exit 0
fi
BRANCH=$(git rev-parse --abbrev-ref HEAD)
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "commit your changes first (the test build is made from the last commit)"; exit 1; }
BASE=$(cat VERSION)
V=$BASE-$NAME
restore() { printf '%s\n' "$BASE" > VERSION; }
trap restore EXIT
printf '%s\n' "$V" > VERSION
./rmshell/build.sh | tail -1
./scripts/package.sh >/dev/null
restore
./rmshell/build.sh >/dev/null       # the local binary gets the normal version back
B=dist/openmove-$V-aarch64.tar.gz
[ -s "$B" ] && [ -s "$B.sha256" ] || { echo "packaging failed"; exit 1; }
git push -q origin "$BRANCH"
COMMIT=$(git rev-parse HEAD)
gh release delete "$TAG" --yes --cleanup-tag >/dev/null 2>&1 || true      # republishing the same name replaces it
gh release create "$TAG" --prerelease --target "$COMMIT" --title "Test build: $NAME" \
  --notes "Test build from branch \`$BRANCH\` ($(git rev-parse --short HEAD)), not a normal release. On the tablet: Settings > Data & about > About > Try a test build..., then type \`$NAME\`. Check for updates goes back to the normal version." \
  "$B" "$B.sha256" | tail -1
echo "test build ready: ask testers to type \"$NAME\" in Settings > Data & about > About > Try a test build..."
