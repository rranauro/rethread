#!/usr/bin/env bash
# Checks that an update never costs an owner a project (#84). The update that took
# the projects out of git deletes the tracked copies from any checkout that pulls
# it, so DEVELOPING.md *Updating* gives the commands for it. They are taken from there
# and run on a throwaway brain, so what DEVELOPING.md says is what is checked.
#
#   tests/update.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }

# Nothing of the machine's git setup, or of its backups, takes part.
export HOME="$T/home" BRAIN_BACKUP_DIR="$T/backups" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null TMPDIR="$T"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
mkdir -p "$HOME"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

# The command blocks of DEVELOPING.md *Updating*, one file each, in order.
awk -v out="$T/block" '/^## /{on=($0=="## Updating")} on&&/^```sh$/{n++; in_block=1; next}
  /^```$/{in_block=0} on&&in_block{print > (out n)}' "$REPO/DEVELOPING.md"
usual="$T/block1" once="$T/block2" recover="$T/block3"
for b in "$usual" "$once" "$recover"; do [ -s "$b" ] || fail "DEVELOPING.md, Updating, gives its commands" "no $(basename "$b")"; done

# A rethread folder from before the change, and an update that makes it: the real .gitignore,
# and no project but Intake.
origin="$T/origin"
mkdir -p "$origin/bin" "$T/brains"; git -C "$origin" init -q -b main
cp "$REPO/bin/brain" "$origin/bin/"
mkdir -p "$origin/plugins/rethread" && cp -R "$REPO/plugins/rethread/scripts" "$origin/plugins/rethread/"
for p in brain-intake kept edited; do
  mkdir -p "$origin/projects/$p"; printf '# %s\n\nline\n' "$p" > "$origin/projects/$p/INSTRUCTIONS.md"
done
printf 'raw\narchive\nwiki\n/sources\nprojects/*/*\n!projects/*/INSTRUCTIONS.md\n' > "$origin/.gitignore"
git -C "$origin" add -A; git -C "$origin" commit -qm before
before="$(git -C "$origin" rev-parse HEAD)"
git -C "$origin" rm -qr --cached projects/kept projects/edited
cp "$REPO/.gitignore" "$origin/.gitignore"
echo changed >> "$origin/projects/brain-intake/INSTRUCTIONS.md"
git -C "$origin" add -A; git -C "$origin" commit -qm update

# An owner's checkout before the update. `edited` was changed on disk, and `made`
# and `bare` were made in Cowork, so git never had them.
install() { # install <name>
  B="$T/brains/$1"
  git clone -q "$origin" "$B" && git -C "$B" reset -q --hard "$before"
  # Set up as bin/brain setup leaves a clone: marked, and naming itself (#140).
  echo "# a rethread folder" > "$B/BRAIN.md"; "$B/bin/brain" where "$B" >/dev/null 2>&1
  printf 'my own line, no newline' >> "$B/projects/edited/INSTRUCTIONS.md"
  for p in kept made; do mkdir -p "$B/projects/$p/content"; echo "$p" > "$B/projects/$p/content/README.md"; done
  mkdir "$B/projects/bare"
  for p in made bare; do { echo "# $p"; seq 2000; } > "$B/projects/$p/INSTRUCTIONS.md"; done
}
# Every file of every project but Intake, with what it holds.
held() { (cd "$B" && find projects -type f ! -path 'projects/brain-intake/*' -exec cksum {} + | sort -k3); }
run() { (cd "$B" && "${2:-bash}" "$1") > "$T/out" 2>&1; }
# unchanged <label> <what they held>: the run failed, said so, and cost no project.
unchanged() {
  if [ "$rc" -ne 0 ] && [ "$(held)" = "$2" ] && [ "$(git -C "$B" rev-parse HEAD)" = "$head" ]; then pass "$1"
  else fail "$1" "exit $rc $(diff <(echo "$2") <(held)) $(cat "$T/out")"; fi
}

for sh in bash zsh; do
  command -v "$sh" >/dev/null || continue
  install "$sh"; was="$(held)"; run "$once" "$sh"
  if [ "$(held)" = "$was" ]; then pass "$sh: the update leaves every project word for word as it was"
  else fail "$sh: the update leaves every project word for word as it was" "$(diff <(echo "$was") <(held)) $(cat "$T/out")"; fi
  if [ "$(git -C "$B" rev-parse HEAD)" = "$(git -C "$origin" rev-parse HEAD)" ]; then pass "$sh: the checkout is updated"
  else fail "$sh: the checkout is updated" "$(cat "$T/out")"; fi
  if tail -1 "$B/projects/brain-intake/INSTRUCTIONS.md" | grep -qx changed; then pass "$sh: Intake's instructions are the update's"
  else fail "$sh: Intake's instructions are the update's" "$(cat "$B/projects/brain-intake/INSTRUCTIONS.md")"; fi
  if st="$(git -C "$B" status --porcelain)"; [ -z "$st" ]; then pass "$sh: git status shows no project"
  else fail "$sh: git status shows no project" "$st"; fi
  if ls "$T"/backups/*.tgz >/dev/null 2>&1; then pass "$sh: a backup was taken first"
  else fail "$sh: a backup was taken first" "$(cat "$T/out")"; fi
  rm -rf "$T/backups"
done

# --- a later update, the usual way -------------------------------------------------
git -C "$origin" checkout -q -b later; echo more >> "$origin/projects/brain-intake/INSTRUCTIONS.md"
git -C "$origin" commit -qam later; git -C "$origin" checkout -q main
install usual; run "$once"; was="$(held)"
git -C "$origin" merge -q --ff-only later; run "$usual"
if [ "$(held)" = "$was" ] && grep -qx more "$B/projects/brain-intake/INSTRUCTIONS.md"; then pass "a later update leaves every project as it was"
else fail "a later update leaves every project as it was" "$(diff <(echo "$was") <(held)) $(cat "$T/out")"; fi

# --- when it doesn't go through ----------------------------------------------------
install diverged; was="$(held)"
git -C "$B" commit -q --allow-empty -m mine; head="$(git -C "$B" rev-parse HEAD)"
run "$once"; rc=$?
unchanged "an update git refuses changes no project, and fails" "$was"

install nobackup; was="$(held)"; head="$before"; touch "$T/notadir"
BRAIN_BACKUP_DIR="$T/notadir/x" run "$once"; rc=$?
unchanged "with no backup, nothing is updated" "$was"

# A tar that packs half an archive and fails, as on a full disk. The backup's own works.
install halfpacked; was="$(held)"; head="$before"; mkdir "$T/bin"
cat > "$T/bin/tar" <<SH
#!/usr/bin/env bash
"$(command -v tar)" "\$@" || exit
[ "\$1" != -cf ] || { head -c 2000 "\$2" > "\$2.half"; mv "\$2.half" "\$2"; exit 1; }
SH
chmod +x "$T/bin/tar"
PATH="$T/bin:$PATH" run "$once"; rc=$?
unchanged "a half-packed archive is never unpacked" "$was"

# --- a project staged but never committed --------------------------------------------
install staged; git -C "$B" add projects/made/INSTRUCTIONS.md; was="$(held)"
if run "$once" && [ "$(held)" = "$was" ]; then pass "a project staged and never committed is kept"
else fail "a project staged and never committed is kept" "$(diff <(echo "$was") <(held)) $(cat "$T/out")"; fi

# --- pulled without the steps --------------------------------------------------------
install plain; git -C "$B" checkout -q -- projects; was="$(held)"
run "$usual"
if [ -f "$B/projects/kept/INSTRUCTIONS.md" ]; then fail "a plain pull deletes a tracked project's instructions, so the recovery is checked" "it didn't"; fi
run "$recover"
if [ "$(held)" = "$was" ]; then pass "a plain pull's deletions are put back as they were"
else fail "a plain pull's deletions are put back as they were" "$(diff <(echo "$was") <(held)) $(cat "$T/out")"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
