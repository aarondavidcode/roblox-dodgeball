#!/usr/bin/env bash
# Verify every repo Luau entry in docs/rojo-manifest.md has a $path in default.project.json
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/default.project.json"
MANIFEST="$ROOT/docs/rojo-manifest.md"

if [[ ! -f "$PROJECT" ]]; then
	echo "check-rojo-sync: missing $PROJECT" >&2
	exit 1
fi

paths_from_manifest() {
	awk '/^## Not synced/{exit} /^\| `scripts\//{match($0, "`([^`]+)`"); print substr($0, RSTART+1, RLENGTH-2)}' "$MANIFEST"
}

errors=0
while IFS= read -r relpath; do
	[[ -z "$relpath" ]] && continue
	if [[ "$relpath" == scripts/ball-physics/src* ]]; then
		if ! grep -q '"$path": "scripts/ball-physics/src"' "$PROJECT"; then
			echo "MISSING in default.project.json: ReplicatedStorage/BallPhysics (scripts/ball-physics/src)" >&2
			errors=$((errors + 1))
		fi
		continue
	fi
	if [[ ! -f "$ROOT/$relpath" ]]; then
		echo "MISSING on disk: $relpath (listed in rojo-manifest.md)" >&2
		errors=$((errors + 1))
		continue
	fi
	if ! grep -Fq "\"\$path\": \"$relpath\"" "$PROJECT"; then
		echo "MISSING \$path in default.project.json: $relpath" >&2
		errors=$((errors + 1))
	fi
done < <(paths_from_manifest)

# Orphan $path entries (Lua under scripts/ that are not the ball-physics tree root)
while IFS= read -r mapped; do
	[[ "$mapped" == scripts/ball-physics/src ]] && continue
	if [[ ! -f "$ROOT/$mapped" ]]; then
		echo "STALE \$path in default.project.json (no file): $mapped" >&2
		errors=$((errors + 1))
	fi
done < <(grep -oE '"\$path": "scripts/[^"]+"' "$PROJECT" | sed 's/"\$path": "//;s/"$//')

if [[ $errors -eq 0 ]]; then
	echo "check-rojo-sync: OK ($(paths_from_manifest | wc -l) manifest paths, project.json aligned)"
	exit 0
fi
echo "check-rojo-sync: $errors problem(s). Update default.project.json and docs/rojo-manifest.md" >&2
exit 1