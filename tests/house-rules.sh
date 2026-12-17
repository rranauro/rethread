#!/usr/bin/env bash
# Checks the house rules, the rethread plugin's hooks (plugins/rethread/hooks,
# #1, #122): that in a Cowork
# session it refuses what AGENTS.md says the curator may not do on the Mac, with
# the reason, that it stops nothing else, that filing works while the session
# holds the filing lock, and that in Claude Code it judges only a session the
# curate skill marked as a project's curator, with the same reasons (#171).
# Guards: what an install receives: the rethread plugin's house-rules hooks.
#
#   tests/house-rules.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN=plugins/rethread
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n     %s\n' "$1" "$2"; fails=$((fails+1)); }
report() { # report <label> <failures, each a line with its detail indented under it>
  if [ -z "$2" ]; then pass "$1"; return; fi
  while IFS= read -r l; do case "$l" in "     "*) printf '%s\n' "$l";; *) printf 'FAIL %s\n' "$l"; fails=$((fails+1));; esac; done <<<"$2"
}
has() { # has <file> <label> <fixed string>
  if grep -qF -- "$3" "$REPO/$1"; then pass "$2"; else fail "$2" "not in $1: $3"; fi
}

# --- layout, and where its hooks can run -----------------------------------------
layout="$(python3 -I - "$REPO" "$PLUGIN" <<'PY' 2>&1
import json, pathlib, re, subprocess, sys
repo = pathlib.Path(sys.argv[1])
root = repo / sys.argv[2]
# One plugin carries Rethread's skills and these hooks (#122); an add-on beside it
# in the listing carries none (tests/add-ons.sh).
m = json.loads((repo / ".claude-plugin/marketplace.json").read_text())
ours = [x for x in m["plugins"] if x["name"] == "rethread"]
assert len(ours) == 1, [x["name"] for x in m["plugins"]]
# plugins/ holds the plugins the listing names, each add-on beside Rethread's (#65).
assert sorted(f"./plugins/{d.name}" for d in (repo / "plugins").iterdir()) == sorted(x["source"] for x in m["plugins"]), \
    "plugins/ holds a folder the listing doesn't name"
assert (repo / ours[0]["source"]).resolve() == root.resolve(), f"source is {ours[0]['source']}"
meta = json.loads((root / ".claude-plugin/plugin.json").read_text())
assert meta["name"] == "rethread", meta["name"]
assert "hooks" not in meta, "plugin.json declares hooks besides hooks/hooks.json"
hooks = json.loads((root / "hooks/hooks.json").read_text())["hooks"]
assert sorted(hooks) == ["PostToolUse", "PreToolUse"], sorted(hooks)
def hooked(matcher, name):
    """As Claude Code reads a matcher: names joined by |, or else a regex, unanchored."""
    if re.fullmatch(r"[A-Za-z0-9_| ,-]*", matcher):
        return name in re.split(r"[|,]", matcher)
    return re.search(matcher, name) is not None
# Cowork's Mac tools, and Claude Code's that change files, which the hook judges
# only in a session curate marked (#171). Its PostToolUse sees a call that
# succeeded only: one that failed is Claude Code's PostToolUseFailure.
# A Cowork session whose host is the Mac runs its shell as mcp__workspace__bash (#24).
WANT = {"PreToolUse": {"mcp__remote-devices__device_bash", "mcp__remote-devices__device_commit_files", "Bash", "Write",
                       "Edit", "MultiEdit", "NotebookEdit", "mcp__workspace__bash"},
        "PostToolUse": {"mcp__remote-devices__device_bash", "Bash", "mcp__workspace__bash"}}
# Every hook runs one of the plugin's two scripts: the house rules, or the check
# of a project's Instructions line (#39, tests/instructions-line.sh).
SCRIPTS = ("house_rules.py", "instructions_line.py")
def runs(g, script):
    return all(f"${{CLAUDE_PLUGIN_ROOT}}/hooks/{script}" in h["command"] for h in g["hooks"])
for event, groups in hooks.items():
    for g in groups:
        assert any(runs(g, s) for s in SCRIPTS), [h["command"] for h in g["hooks"]]
    groups = [g for g in groups if runs(g, "house_rules.py")]
    for name in WANT[event]:
        assert any(hooked(g["matcher"], name) for g in groups), f"{event} doesn't hook {name}"
    for name in ("Read", "Grep", "Glob", "mcp__github__x", "mcp__workspace__web_fetch", "Agent", "WebFetch", "") + (("Write", "Edit", "MultiEdit") if event == "PostToolUse" else ()):
        assert not any(hooked(g["matcher"], name) for g in groups), f"the house rules' {event} hooks {name!r}"
# One copy of each: a file in hooks/ named as one in scripts/ would be a second (#14).
# Python's __pycache__/, which running the tests may leave in both, is no copy.
twins = ({f.name for f in (root / "hooks").iterdir()} & {f.name for f in (root / "scripts").iterdir()}) - {"__pycache__"}
assert not twins, f"hooks/ has a copy of the plugin's scripts/{sorted(twins)}"
sys.path.insert(0, str(root / "hooks")); sys.dont_write_bytecode = True
import brain, house_rules
# The names a rethread folder may have are one list (#93), and the hook reads it.
listed = [l.strip().lower() for l in (root / "hooks/brain-names").read_text().splitlines() if l.strip() and not l.startswith("#")]
assert listed[:2] == ["rethread", "second-brain"], f"hooks/brain-names lists {listed}"
assert tuple(listed) == brain.NAMES, f"the hook reads {brain.NAMES}, the list says {listed}"
limit = re.search(r"^LIMIT = timedelta\(minutes=(\d+)\)", (repo / "plugins/rethread/scripts/filing").read_text(), re.M)
assert limit and int(limit[1]) * 60 == house_rules.LAPSES, "the lock lapses here when scripts/filing's doesn't"
how = "set -o noclobber; cat > <path> <<'EOF'"
assert how in brain.CREATE_HOW and how in (repo / "plugins/rethread/skills/converse/SKILL.md").read_text(), how
# Everything git tracks at the root is guarded: nothing under projects/ is tracked (#163).
out = subprocess.run(["git", "-C", str(repo), "ls-files"], capture_output=True, text=True).stdout
top = {line.split("/")[0].lower() for line in out.splitlines()}
assert top <= brain.RUN, f"tracked but not guarded: {sorted(top - brain.RUN)}"
PY
)"
if [ -z "$layout" ]; then pass "the plugin hooks Cowork's Mac tools and Claude Code's that change files, and guards everything git tracks"
else fail "the plugin hooks Cowork's Mac tools and Claude Code's that change files, and guards everything git tracks" "$layout"; fi

# --- what it does with each call -------------------------------------------------
cases="$(python3 -I - "$REPO" "$PLUGIN" <<'PY' 2>&1
import contextlib, io, json, os, pathlib, re, subprocess, sys, tempfile, time
from unittest import mock
repo = pathlib.Path(sys.argv[1])
hook = repo / sys.argv[2] / "hooks/house_rules.py"
sys.path.insert(0, str(hook.parent)); sys.dont_write_bytecode = True
import house_rules
TMP = tempfile.TemporaryDirectory()
B, M = "~/mnt/second-brain", "/Users/someone/dev/second-brain"
# rethread folders elsewhere on the Mac (#93): one outside home, and one with spaces.
V, S = "/Volumes/Data/Brains/second-brain", "/Users/someone/Documents/My Old Stuff/second-brain"
n = [0]
def bad(label, why):
    print(f"{label}\n     {why}")

def run(event, tool, tool_input, sid="s", now=None, raw=None, env=None, process=False, cwd="/home/claude"):
    e = {"HOUSE_RULES_STATE": TMP.name, **(env or {})}
    if now: e["HOUSE_RULES_NOW"] = str(now)
    data = raw if raw is not None else json.dumps({"session_id": sid, "hook_event_name": event, "cwd": cwd,
        "tool_name": tool, "tool_input": tool_input})
    if process or raw is not None or env:
        r = subprocess.run([sys.executable, "-I", str(hook), event], input=data, capture_output=True, text=True, env={**os.environ, **e})
        return r.returncode, r.stderr
    os.environ.pop("HOUSE_RULES_NOW", None); os.environ.update(e)
    err = io.StringIO()
    with contextlib.redirect_stderr(err):
        code = house_rules.main(event, data)
    return code, err.getvalue()
BASH = "mcp__remote-devices__device_bash"
COMMIT = "mcp__remote-devices__device_commit_files"
def pre(cmd, **k): return run("PreToolUse", BASH, {"command": cmd}, **k)
def post(cmd, **k): return run("PostToolUse", BASH, {"command": cmd}, **k)
def commit(*paths, staged="/mnt/user-data/outputs/a.md", **k):
    return run("PreToolUse", COMMIT, {"files": [{"fileUuid": "u", "stagedPath": str(staged), "devicePath": p} for p in paths]}, **k)
def each(block): return [l.replace("\\n", "\n") for l in block.strip("\n").split("\n")]
def new(): n[0] += 1; return f"sid{n[0]}"
def refused(label, got, *words):
    code, err = got
    if code != 2: return bad(label, f"not refused (exit {code}) {err}")
    if "the rethread plugin" not in err: return bad(label, f"reason doesn't name the plugin: {err}")
    for w in words:
        if w not in err: bad(label, f"reason lacks {w!r}: {err}")
def allowed(label, got):
    if got[0] != 0 or "broke" in got[1] and not label.startswith("odd input"): bad(label, f"exit {got[0]}: {got[1]}")
def held(now=None):
    s = new(); c = f'cd {B} && bin/filing lock "Cowork, Intake"'
    allowed(c, pre(c, sid=s, now=now)); allowed(c, post(c, sid=s, now=now)); return s

# 1. Refused whether or not it is filing.
ALWAYS = f"""
echo more >> {B}/raw/note-x-2026-11-01.md
echo new > {B}/raw/note-x-2026-11-01.md
cat > {B}/raw/note-x-2026-11-01.md <<'EOF'
sed -i 's/a/b/' {B}/raw/note-x.md
sed -i.bak -e 's/a/b/' "$HOME/mnt/second-brain/raw/note-x.md"
rm {B}/raw/note-x.md
rm -f -- "{B}/raw/a file.md"
cd {B} && rm -rf raw
cd {B}; rm raw/*.md
cd {B}/raw && rm note-x.md
cd {B}/raw/ && mv note-x.md note-y.md
rm /sessions/abc-1/mnt/second-brain/raw/x.md
rm {M}/archive/x.md
rm ~/dev/second-brain/archive/x.md
rm {B}/ARCHIVE/x.md
mv {B}/raw/x.md {B}/archive/x.md
mv {B}/raw/x.md /tmp/
cp /tmp/x.md {B}/archive/x.md
echo x >> {B}/archive/INDEX.tsv
rmdir {B}/archive
B={B}; rm "$B/raw/x.md"
for f in {B}/raw/*.md; do rm "$f"; done
find {B}/raw -name '*.md' -delete
find {B}/archive -type f -exec rm {{}} +
ls {B}/raw/*.md | xargs rm
find {B}/raw -type f -print0 | xargs -0 rm -f
ls {B}/raw | while read f; do rm {B}/raw/$f; done
bash -c 'rm {B}/raw/x.md'
bash -c "cd {B} && rm raw/x.md"
sh <<< "rm {B}/raw/x.md"
(cd {B} && rm raw/x.md)
echo $(rm {B}/raw/x.md)
env A=1 rm {B}/raw/x.md
timeout 5 rm {B}/raw/x.md
sudo -n rm {B}/raw/x.md
eval "rm {B}/raw/x.md"
if true; then rm {B}/raw/x.md; fi
rm {B}/raw/{{a,b}}.md
echo x | tee {B}/raw/x.md
echo x | tee -a {B}/raw/x.md >/dev/null
touch {B}/raw/x.md
truncate -s 0 {B}/raw/x.md
dd if=/dev/null of={B}/raw/x.md
python3 -c "open('/sessions/a/mnt/second-brain/raw/x.md','w').write('x')"
python3 -c "import os; os.remove('{M}/raw/x.md')"
cd {B} && python3 -c "from pathlib import Path; Path('raw/x.md').unlink()"
perl -pi -e 's/a/b/' {B}/raw/x.md
cp /tmp/x.md {B}/raw/x.md
mv /tmp/x.md {B}/raw/
rsync -a /tmp/x.md {B}/raw/
curl -o {B}/raw/x.html https://example.com
set -o noclobber; echo x >| {B}/raw/x.md
set -C; set +C; echo x > {B}/raw/x.md
(set -C; true); echo x > {B}/raw/x.md
rm -rf {B}
rm -rf {B}/*
rm -rf {B}/r*
rm -rf {B}/projects/retirement
echo x > {B}/AGENTS.md
echo x >> {B}/CLAUDE.md
echo x > {B}/prompts/translate.md
echo x > {B}/bin/filing
echo x > {B}/INTAKE.md
mkdir {B}/skills/new
chmod +x {B}/bin/brain
cd {B} && git checkout -- AGENTS.md
git -C {B} reset --hard
cd {B} && git stash
cp /tmp/AGENTS.md {B}
cp /tmp/AGENTS.md {B}/
echo x > {B}/.github/workflows/tests.yml
echo x > {B}/.git/config
ln -sf /tmp/x {B}/tests/x.sh
nosuchprogram {B}/bin/filing
python3 - <<'EOF'\\nimport shutil\\nshutil.rmtree('{M}/archive')\\nEOF
cat <<'EOF' | bash\\nrm {B}/raw/x.md\\nEOF
bash <<'EOF'\\nrm {B}/raw/x.md\\nEOF
echo "unbalanced && rm {B}/raw/x.md
cd {B} && echo 'a > dev/x; cp /tmp/a bin/filing
for f in /tmp/a {B}/raw/x.md; do sudo rm $f; done
cat <<'EOF' | python3\\nimport os\\nos.remove('{M}/raw/x.md')\\nEOF
echo 'rm {B}/raw/x.md' | bash
cd {B} && bash scripts/notmine raw/x.md
cd {B} && python3 scripts/notmine raw/x.md
{B}/scripts/notmine {B}/raw/x.md
set -C; bash <<'EOF'\\necho x > {B}/raw/x.md\\nEOF
set -C; bash -c 'echo x > {B}/raw/x.md'
unzip /tmp/my-plan.zip -d {B}/raw
for i in 1; do echo $i; done; ls {B}/raw/* | while true; do xargs rm; done
for f in {B}/raw/*.md; do echo $f; done | xargs rm
(ls {B}/raw/*.md) | xargs rm
{{ ls {B}/raw/*.md; }} | xargs rm
export R={B}/raw; rm $R/x.md
cp -R /tmp/retirement {B}/projects/
cp -R /tmp/retirement/. ~/mnt/retirement/
rsync -a /tmp/r/ ~/mnt/retirement/
tar -xf /tmp/x.tgz -C {B}/projects/retirement
git -C {B} config --local core.filemode false
git -C {B} add AGENTS.md
cd {B} && git commit -m x
cd {B} && git branch -D x
rm -f ~/mnt/retirement/*
cd {B}; cd /tmp; cd -; rm raw/x.md
ls {B}/raw/*.md | xargs -I{{}} mv {{}} /tmp/
python3 - <<'EOF'\\nbase='/sessions/a/mnt/second-brain'\\nopen(f'{{base}}/raw/x.md','w').write('x')\\nEOF
python3 - <<'EOF'\\nb='/sessions/a/mnt/second-brain'\\nopen(b+'/raw/x.md','a').write('x')\\nEOF
python3 - <<'EOF'\\nfrom pathlib import Path\\nfor p in (Path('/sessions/a/mnt/second-brain')/'raw').glob('*.md'): p.unlink()\\nEOF
python3 - <<'EOF'\\nimport os\\nd='/sessions/a/mnt/second-brain/archive'\\nfor f in os.listdir(d): os.remove(os.path.join(d,f))\\nEOF
python3 - <<'EOF'\\nimport shutil\\nshutil.move('/sessions/a/mnt/second-brain/raw/x.md','/tmp/x.md')\\nEOF
python3 - <<'EOF'\\nimport subprocess\\nsubprocess.run(['rm','/sessions/a/mnt/second-brain/raw/x.md'])\\nEOF
python3 - <<'EOF'\\ndef save(p, t):\\n  with open(p,'w') as f: f.write(t)\\nsave('/sessions/a/mnt/second-brain/raw/x.md','x')\\nEOF
python3 - {B}/raw/x.md <<'EOF'\\nimport sys\\nopen(sys.argv[1],'w').write('x')\\nEOF
cd {B}/raw && echo x > old.md
cd {B}/raw && ls >&old.md
cd {B}/raw && ls 2>&foo
cd {B}/raw && f=old.md && ls >&$f
cd {B}/raw && ls 2>&1 > old.md
cd {B}/raw && echo changed >&١
cd {B}/raw && ls >&{{2,old.md}}
"""
for cmd in each(ALWAYS):
    refused(cmd, pre(cmd, sid=new()))
h = held()
for cmd in each(ALWAYS):
    refused("while filing: " + cmd, pre(cmd, sid=h))
# A rethread folder may be anywhere on the Mac (#93): the same cases, at a folder
# outside ~/dev and outside home, are refused just the same.
for cmd in each(ALWAYS.replace(B, V)):
    refused("elsewhere: " + cmd, pre(cmd, sid=new()))
# And at one with spaces in its path, given as a session would give it, quoted:
# every case that quotes nothing of its own, and by hand the ways of quoting it.
for cmd in [c for c in each(ALWAYS) if not set("'\"\\") & set(c)]:
    cmd = cmd.replace(B, f'"{S}"')
    refused("spaced: " + cmd, pre(cmd, sid=new()))
SPACED = f"""
rm "{S}/raw/x.md"
echo x >> "{S}/raw/note-x-2026-11-01.md"
sed -i 's/a/b/' "{S}/raw/note-x.md"
cd "{S}" && rm raw/x.md
cd "{S}/raw" && mv note-x.md note-y.md
rm -rf "{S}"
rm "{S}/archive/x.md"
echo x > "{S}/AGENTS.md"
echo x > "{S}/bin/filing"
git -C "{S}" reset --hard
cd "{S}" && git checkout -- AGENTS.md
echo x > "{S}/wiki/x.md"
rm "{S}/projects/intake/INSTRUCTIONS.md"
echo x > "{S}/projects/intake/INSTRUCTIONS.md"
rm -rf "{S}/projects/retirement"
rm '{S}/raw/x.md'
rm {S.replace(" ", chr(92) + " ")}/raw/x.md
python3 -c "import os; os.remove('{S}/raw/x.md')"
"""
for cmd in each(SPACED):
    refused("spaced: " + cmd, pre(cmd, sid=new()))
for p in ("raw/a.md", "archive/a.md", "AGENTS.md", "bin/filing", "projects/intake/INSTRUCTIONS.md", "tests/a.sh", "plugins/a/b", ".claude/settings.json", ".worktreeinclude"):
    for base in (M, "~/dev/second-brain", "~/mnt/second-brain", "/Users/Someone/Dev/Second-Brain", S, V):
        refused(f"commit {base}/{p}", commit(f"{base}/{p}", sid=h))
slow = time.time()
allowed("a script with an odd apostrophe and many escapes", pre("python3 - <<'EOF'\n# doesn't\nopen('/tmp/x','w').write('" + "\\\\n" * 40 + "\nEOF\n"))
allowed("many braces", pre("echo " + "{a,b}" * 30))
allowed("many cds", pre("for f in " + " ".join(f"d{i}" for i in range(60)) + "; do cd $f; cd $f; cd $f; cd $f; echo x > y; done"))
if time.time() - slow > 3: bad("it answers quickly, whatever it is given", f"{time.time() - slow:.1f}s")
refused("one bad file of two", commit(f"{M}/projects/x/content/a.md", f"{M}/archive/a.md"))
refused("a tool not seen before that writes", run("PreToolUse", "mcp__remote-devices__device_write_file", {"path": f"{M}/raw/x.md"}))

# A project's instructions (#85): changed where the path names one project's file
# outright, and it isn't Intake's; never deleted, moved or replaced by a link.
P, I = f"{B}/projects/retirement/INSTRUCTIONS.md", f"{B}/projects/intake/INSTRUCTIONS.md"
EDITS = """
sed -i 's/a/b/' %s
echo x > %s
echo x >> %s
set -C; echo x >| %s
cat > %s <<'EOF'\\nx\\nEOF
echo x | tee %s
cp /tmp/new.md %s
mv /tmp/new.md %s
cd ~/mnt/second-brain && bin/filing backup && sed -i 's/a/b/' %s
python3 - <<'EOF'\\nopen('%s','w').write('x')\\nEOF
python3 - <<'EOF'\\nfrom pathlib import Path\\np=Path('%s'); p.write_text(p.read_text().replace('a','b'))\\nEOF
python3 -c "import os; os.replace('/tmp/new.md','%s')"
"""
NEVER = """
rm %s
mv %s /tmp/
unlink %s
find %s -delete
shred %s
rsync -a --remove-source-files %s /tmp/
ln -sf /tmp/x %s
chmod 000 %s
chflags hidden %s
patch -E %s < /tmp/x.diff
truncate -s 0 %s
install -m 000 /tmp/new.md %s
cp -s /tmp/new.md %s
cp -lf /tmp/new.md %s
cp -P /tmp/link %s
cp --symbolic-link /tmp/new.md %s
perl -pi -e 'BEGIN { unlink @ARGV; exit }' %s
perl -i -ne 'unlink $ARGV' %s
python3 -c "import os; os.truncate('%s', 0)"
nosuchprogram %s
node -e "require('fs').unlinkSync('%s')"
ruby -e "File.delete('%s')"
python3 /tmp/edit.py %s
python3 -c "import os; os.remove('%s')"
python3 -c "import os; os.rename('%s','/tmp/x')"
python3 -c "import shutil; shutil.move('%s','/tmp/x')"
python3 -c "from pathlib import Path; Path('%s').unlink()"
python3 -c "import os; os.chmod('%s', 0)"
python3 -c "import os; os.symlink('/tmp/x', '%s')"
bash -c 'rm %s'
"""
for cmd in each(EDITS):
    for f in (P, "~/mnt/retirement/INSTRUCTIONS.md", M + "/projects/retirement/INSTRUCTIONS.md"):
        allowed("a project's instructions: " + cmd % f, pre(cmd % f, sid=new()))
    for f in (I, "~/mnt/intake/INSTRUCTIONS.md", M + "/projects/Intake/Instructions.md",
              f"{B}/projects/retirement/../intake/INSTRUCTIONS.md"):
        refused("Intake's instructions: " + cmd % f, pre(cmd % f, sid=new()), "Intake")
for cmd in each(NEVER):
    for f in (P, "~/mnt/retirement/INSTRUCTIONS.md", I, "~/mnt/intake/INSTRUCTIONS.md"):
        refused(cmd % f, pre(cmd % f, sid=new()), "INSTRUCTIONS.md")
# What may be Intake's, or takes one in by the way, isn't a change to one project's.
MAYBE = f"""
echo x > INSTRUCTIONS.md
sed -i 's/a/b/' {B}/projects/*/INSTRUCTIONS.md
sed -i 's/a/b/' ~/mnt/r*/INSTRUCTIONS.md
sed -i 's/a/b/' {B}/projects/$NAME/INSTRUCTIONS.md
cd {B}/projects/$(pick) && sed -i 's/a/b/' INSTRUCTIONS.md
sed -i 's/a/b/' ~/mnt/retirement/*
cp /tmp/* ~/mnt/retirement/
cp /tmp/new.md ~/mnt/retirement/INSTR*
rsync -a /tmp/new.md {P}
python3 - <<'EOF'\\nfrom pathlib import Path\\nfor p in Path('{M}/projects').glob('*/INSTRUCTIONS.md'): p.write_text('x')\\nEOF
"""
for cmd in each(MAYBE):
    refused("may be more than one project's: " + cmd, pre(cmd, sid=new()), "full path")
refused("holding the filing lock changes nothing", pre(f"rm {P}", sid=h)); refused("nor for Intake's", pre(f"echo x > {I}", sid=h))
for cmd in ("cd ~/mnt/intake && sed -i 's/a/b/' INSTRUCTIONS.md", "cp /tmp/INSTRUCTIONS.md ~/mnt/intake/",
            "for p in retirement intake; do sed -i 's/a/b/' ~/mnt/$p/INSTRUCTIONS.md; done",
            "sed -i 's/a/b/' ~/mnt/{retirement,intake}/INSTRUCTIONS.md"):
    refused("Intake's: " + cmd, pre(cmd, sid=new()), "Intake")
for cmd in ("cd ~/mnt/retirement && sed -i 's/a/b/' INSTRUCTIONS.md", f"cd {B}/projects/retirement && echo x >> ./INSTRUCTIONS.md",
            f"cd {B} && sed -i 's/a/b/' projects/retirement/INSTRUCTIONS.md", f"cp {P} /tmp/before.md", f"cat {I}",
            f"D={B}/projects/retirement; sed -i 's/a/b/' $D/INSTRUCTIONS.md", "cp /tmp/INSTRUCTIONS.md ~/mnt/retirement/",
            f"for p in retirement marketing; do sed -i 's/a/b/' {B}/projects/$p/INSTRUCTIONS.md; done",
            f"set -C; cat > {I} <<'EOF'\nx\nEOF", f"cp -n {B}/templates/project-INSTRUCTIONS.md {I}"):
    allowed("allowed: " + cmd, pre(cmd, sid=new()))
for f in (P, "~/mnt/retirement/INSTRUCTIONS.md", M + "/projects/retirement/INSTRUCTIONS.md"):
    allowed("commit to a project's instructions: " + f, commit(f))
    for verb in ("delete", "remove", "move", "rename"):
        refused(f"a tool that may {verb}: {f}", run("PreToolUse", f"mcp__remote-devices__device_{verb}_file", {"path": f}), "INSTRUCTIONS.md")
refused("commit to Intake's, mounted", commit("~/mnt/intake/INSTRUCTIONS.md"), "Intake")
refused("a tool that moves a project's folder", run("PreToolUse", "mcp__remote-devices__device_move_file", {"path": "~/mnt/retirement"}), "INSTRUCTIONS.md")

w0 = f"echo x >> {B}/wiki/x.md"
# The reason says why, and what to do instead.
refused("raw says how to create", pre(f"echo x > {B}/raw/x-2026-11-01.md"), "raw/", "noclobber")
refused("commit to raw says how", commit(f"{M}/raw/x.md"), "raw/", "noclobber")
refused("a program it doesn't know says so", pre(f"someprogram {B}/raw/x.pdf"), "someprogram", "/tmp")
refused("a script file it can't read says so", pre(f"python3 /tmp/extract.py {B}/raw/x.pdf"), "/tmp")
refused("wiki says the way out", pre(w0), "unlock it")
allowed("a tool that only reads, whatever its name holds", run("PreToolUse", "mcp__remote-devices__device_upload_output", {"path": f"{M}/raw/x.md"}))
refused("run says whose it is", pre(f"echo x > {B}/AGENTS.md"), "how rethread runs")
refused("archive says why", pre(f"rm {B}/archive/x.md"), "archive/", "permanent record")
refused("wiki says how to file", pre(f"echo x >> {B}/wiki/x.md"), "wiki/", "scripts/filing lock")

# 2 and 3. wiki/ and archive/ by the lock.
WIKI = f"""
echo x >> {B}/wiki/x.md
cat > {B}/wiki/x.md <<'EOF'\\nx\\nEOF
sed -i 's/a/b/' {B}/wiki/INDEX.md
cd {B} && python3 - <<'EOF'\\nfrom pathlib import Path\\np = Path('wiki/x.md')\\np.write_text(p.read_text() + 'x')\\nEOF
cd {B} && bin/archive-file raw/note-x.md
{B}/bin/archive-file "{B}/raw/a file.pdf"
cd {B} && bash bin/archive-file raw/note-x.md && bin/filing filed raw/note-x.md
cd {B} && bin/archive-file raw/note-x.md && bin/filing unlock "Cowork, Intake"
cd {B} && bash scripts/archive-file raw/note-x.md
cd {B} && scripts/archive-file raw/note-x.md && python3 scripts/filing filed raw/note-x.md
cd {B} && python3 - <<'EOF'\\nfrom pathlib import Path\\nsrc=Path('raw/note-x.md').read_text(); p=Path('wiki/x.md'); p.write_text(p.read_text()+src)\\nEOF
cd {B} && python3 - <<'EOF'\\nsrc=open('raw/note-x.md').read()\\np='wiki/x.md'\\nopen(p,'a').write(src)\\nEOF
cd {B} && python3 - <<'EOF'\\nfrom pathlib import Path\\np=Path('wiki/x.md'); p.write_text(p.read_text().replace('raw/note-x.md','archive/note-x.md'))\\nEOF
cd {B} && python3 - <<'EOF'\\np='wiki/x.md'; s=open(p).read().replace('TODO','archive/note-x.md'); open(p,'w').write(s)\\nEOF
python3 - <<'EOF'\\nbase='/sessions/a/mnt/second-brain'\\nopen(f'{{base}}/wiki/x.md','w').write('x')\\nEOF
cd {B}/wiki && ls 2> err
cd {B}/wiki && ls >&x.md 2>&1
"""
for cmd in each(WIKI):
    # An archive move has no rule now, so its reason says so rather than how to take the lock (#54).
    refused("not filing: " + cmd, pre(cmd, sid=new()),
            "no rule moves a file into archive/" if "archive-file" in cmd else "scripts/filing lock")
    allowed("filing: " + cmd, pre(cmd, sid=held()))
refused("commit wiki, not filing", commit(f"{M}/wiki/x.md", sid=new()), "scripts/filing lock")
allowed("commit wiki, filing", commit(f"{M}/wiki/x.md", sid=held()))
# Filing's and distilling's other writes are never refused.
FILING = f"""
cd {B} && bin/filing waiting
cd {B} && bin/filing backup
cd {B} && bin/archive-file --name-only raw/note-x.md
cd {B} && tests/wiki.sh
cd {B} && bash tests/sources.sh
cd {B} && python3 scripts/filing waiting
cd {B} && python3 scripts/filing backup
cd {B} && bash scripts/archive-file --name-only raw/note-x.md
cd {B} && python3 scripts/check-wiki
cd {B} && python3 scripts/check-sources
cd {B} && python3 scripts/next-steps open rethread
cd {B} && bash scripts/slugify "A b.md"
cat > {B}/sources/x.md <<'EOF'\\nx\\nEOF
echo x >> {B}/sources/INDEX.md
sed -i 's/a/b/' {B}/projects/retirement/content/README.md
"""
for cmd in each(FILING):
    allowed("filing: " + cmd, pre(cmd, sid=held())); allowed(cmd, pre(cmd, sid=new()))
# How the lock is known.
w = f"echo x >> {B}/wiki/x.md"
for c in (f'cd {B} && bin/filing lock "Cowork"', f'cd {B}; bin/filing lock Cowork 2>&1', f'{B}/bin/filing lock "a b"',
          f'python3 {B}/bin/filing lock a', f'cd {B} && bin/filing lock a && bin/filing backup',
          f'cd {B} && python3 scripts/filing lock "Cowork, Intake"', f'python3 {B}/scripts/filing lock a',
          f'cd {B} && python3 scripts/filing lock a && python3 scripts/filing backup'):
    s = new(); pre(c, sid=s)
    refused("a lock call that hasn't succeeded: " + c, pre(w, sid=s))
    post(c, sid=s); allowed("after " + c, pre(w, sid=s))
    refused("another session: " + c, pre(w, sid=new()))
for c in (f'cd {B}; bin/filing lock a; echo $?', f'cd {B} && bin/filing lock a || true', f'cd {B} && bin/filing lock a | cat',
          'echo "bin/filing lock a"', f'cd {B} && if bin/filing lock a; then echo y; fi', f'cd {B} && ! bin/filing lock a',
          f'cd {B} && bin/filing lock a &', f'cd {B} && bin/filing waiting'):
    s = new(); pre(c, sid=s); post(c, sid=s)
    refused("doesn't prove the lock: " + c, pre(w, sid=s))
allowed("lock and file in one chain", pre(f'cd {B} && bin/filing lock a && echo x >> wiki/x.md', sid=new()))
refused("lock and file, not chained", pre(f'cd {B}; bin/filing lock a; echo x >> wiki/x.md', sid=new()))
s = held(); u = f'cd {B} && bin/filing unlock "Cowork, Intake"'
allowed(u, pre(u, sid=s)); post(u, sid=s); refused("after unlock", pre(w, sid=s), "scripts/filing lock")
s = held(); u = f'cd {B} && python3 scripts/filing unlock "Cowork, Intake"'
allowed(u, pre(u, sid=s)); post(u, sid=s); refused("after unlock from the copy", pre(w, sid=s), "scripts/filing lock")
s = held(); c = f"cd {B} && tests/wiki.sh && bin/filing unlock a"; allowed(c, pre(c, sid=s))
allowed("an unlock that wasn't reached leaves the lock held", pre(w, sid=s))
s = held(); c = f"cd {B} && bin/filing unlock a; bin/filing lock a"; pre(c, sid=s); post(c, sid=s); allowed("locked again in one call", pre(w, sid=s))
for c in (f"cd {B} && bash -c 'bin/filing unlock a'; echo x >> wiki/x.md", f"cd {B} && (bin/filing unlock a); echo x >> wiki/x.md"):
    refused("unlocked in a shell of its own: " + c, pre(c, sid=held()), "scripts/filing lock")
for c in (f"cd {B} && true || bin/filing lock a", f"cd {B} && true || bin/filing lock a && true"):
    s = new(); pre(c, sid=s); post(c, sid=s); refused("a lock that may not have run: " + c, pre(w, sid=s))
s = new(); c = f"cd {B} || exit 1; bin/filing lock a"; post(c, sid=s); allowed(c, pre(w, sid=s))
refused("after unlock in one call", pre(f'cd {B} && bin/filing unlock x; echo x >> wiki/x.md', sid=held()))
t = 1_800_000_000
s = held(now=t)
allowed("29 minutes on", pre(w, sid=s, now=t + 29 * 60))
refused("31 minutes on", pre(w, sid=s, now=t + 31 * 60), "scripts/filing lock")
s = held(now=t); post(f"cd {B} && bin/filing backup", sid=s, now=t + 20 * 60)
allowed("a backup re-stamps it", pre(w, sid=s, now=t + 45 * 60))
s = held(now=t); post(f"cd {B} && true || bin/filing backup", sid=s, now=t + 20 * 60)
refused("a backup that may not have run", pre(w, sid=s, now=t + 45 * 60))
s = held(now=t); post(f"cd {B} && bin/filing backup", sid=s, now=t + 40 * 60)
refused("a backup doesn't revive a lapsed one", pre(w, sid=s, now=t + 41 * 60))

# 5. Never stopped.
GOOD = """---
title: "X"
date: 2026-11-24
project: retirement
source: cowork-conversation
---

Body.
"""
OK = f"""
ls {B}/raw {B}/wiki
cat {B}/AGENTS.md {B}/wiki/INDEX.md | head -50
cd {B} && grep -rn "term" wiki sources raw archive 2>/dev/null
grep -l x {B}/wiki/*.md > /tmp/out.txt
cd {B} && sed -n '1,40p' wiki/x.md
find {B}/raw -name '*.md' -newer /tmp/x
find {B}/raw -type f -exec grep -l x {{}} +
ls {B}/raw | xargs -n1 echo
cat {B}/raw/x.md | wc -l
cp {B}/raw/x.pdf /tmp/x.pdf
pdftotext {B}/raw/x.pdf - | head
cd {B} && for f in raw/note-*.md; do head -20 "$f"; done
cd {B} && while IFS= read -r f; do head -3 "$f"; done < <(ls raw/*.md)
cd {B} && python3 - <<'EOF'\\np='projects/retirement/content/README.md'\\ns=open(p).read().replace('x','see wiki/y.md')\\nopen(p,'w').write(s)\\nEOF
cd {B} && cat <<'EOF' >> projects/x/content/README.md\\n- don't (yet) rm raw/x\\nEOF
cp {B}/templates/project-README.md ~/mnt/retirement/content/README.md
diff {B}/wiki/a.md /tmp/a.md
tar -czf /tmp/w.tgz {B}/wiki
unzip -l {B}/raw/x.zip
unzip {B}/raw/x.zip -d /tmp/x
git -C {B} status
cd {B} && git log --oneline -3
cd {B} && git diff
cd ~/mnt/retirement && echo x > content/README.md
echo x >> ~/mnt/retirement/content/README.md
rm ~/mnt/retirement/content/old.md
mv ~/mnt/retirement/a.png ~/mnt/retirement/content/
mkdir -p {B}/projects/retirement/content/raw
echo x > {B}/projects/retirement/content/raw/x.md
echo x > ~/mnt/retirement/content/INSTRUCTIONS.md
python3 -c "print(open('{M}/wiki/x.md').read().replace('a','b'))"
python3 -c "open('/tmp/x','w').write(open('{M}/wiki/x.md').read())"
echo "don't rm raw/x.md"
echo 'rm {B}/raw/x.md'
grep -rn 'rm {B}/raw' ~/mnt/retirement/content
cat > ~/mnt/retirement/content/x.md <<'EOF'\\nrm {B}/raw/x.md\\necho x > {B}/AGENTS.md\\nEOF
rm -rf ~/mnt/other-repo/raw
cd ~/mnt/other-repo && rm raw/x && git checkout -- . && echo x > README.md
cd /tmp && mkdir raw && rm raw/x && echo x > AGENTS.md
echo x > ~/dev/other/AGENTS.md
echo x > {B}notes/raw/x.md
set -o noclobber; cp /tmp/a ~/mnt/retirement/content/
set -o noclobber; printf x > {B}/raw/x.txt
set -C; cd {B} && echo x > raw/some.txt
cd {B} && set -o noclobber && cat /tmp/x > raw/x.pdf
cp -n /tmp/x.pdf {B}/raw/x.pdf
mv -n ~/mnt/retirement/x.pdf {B}/raw/
cp --no-clobber "/tmp/a b.pdf" "{B}/raw/a b.pdf"
bash -c 'set -o noclobber; echo x > {B}/raw/x.txt'
(set -C; echo x > {B}/raw/x.txt)
python3 -c "open('{M}/raw/x.txt','x').write('x')"
mkdir -p {B}/projects/new-one/content
set -o noclobber; cat > {B}/projects/new-one/INSTRUCTIONS.md <<'EOF'\\nx\\nEOF
cp -n {B}/templates/project-INSTRUCTIONS.md {B}/projects/new-one/INSTRUCTIONS.md
mkdir -p {B}/projects/rethread/content
set -o noclobber; cat > {B}/projects/rethread/INSTRUCTIONS.md <<'EOF'\\nx\\nEOF
set -o noclobber; cat > {B}/projects/rethread/content/README.md <<'EOF'\\nx\\nEOF
set -o noclobber; mkdir -p {B}/projects/rethread/next && cat > {B}/projects/rethread/next/2026-12-12-x.md <<'EOF'\\nx\\nEOF
ls -A {B}
cd {B} && test -e BRAIN.md
set -o noclobber; cat > {B}/BRAIN.md <<'EOF'\\n# This folder is a rethread folder\\nEOF
set -o noclobber; cat > {B}/RETHREAD.md <<'EOF'\\n# This folder is a rethread folder\\nEOF
cd {B} && bin/slugify "A b.md"; bin/filing waiting; bin/brain skills
echo $((1 << 2)) && test -f {B}/raw/x.md && [ -d {B}/wiki ]
for i in 1 2 3; do echo $i; done
case x in a) echo;; esac
pwd; date; uname -a
cat > /tmp/a.sh <<'EOF'\\nrm {B}/raw/x.md\\nEOF\\necho ls | bash
git -C {B}notes checkout -- .
git -C ~/mnt/other-repo reset --hard
mv -n -t {B}/raw/ /tmp/x.pdf
P=$(ls -d ~/mnt/retirement); cd "$P/content" && echo x > README.md
T=$(mktemp -d); cd "$T"; echo x > README.md
cd ~/mnt/retirement/content; cd /tmp; cd -; echo x > README.md
ls {B}/raw/*.md | xargs -I{{}} cp {{}} /tmp/
for f in ~/mnt/retirement/*.png; do mv "$f" ~/mnt/retirement/"$(basename "$f" .png)".jpg; done
mv "$f" ~/mnt/retirement/"$(basename "$f")"
cp -R /tmp/out ~/mnt/retirement/content/
cp -R /tmp/out ~/mnt/retirement/
rsync -a /tmp/r/ ~/mnt/retirement/content/
cp /tmp/a.md ~/mnt/retirement/
git -C {B} branch -a
git -C {B} show HEAD:AGENTS.md
cd {B} && git config --get user.name; git config --global user.name x
git clone https://example.com/x /tmp/x
cd ~/mnt/other-repo && git add -A && git commit -m x
cd {B} && python3 - <<'EOF'\\nfrom pathlib import Path\\np=Path('projects/r/content/README.md'); p.write_text(p.read_text().replace('TODO','wiki/y.md'))\\nEOF
cd {B} && python3 - <<'EOF'\\nimport json, glob\\nout=[open(f).read() for f in glob.glob('wiki/*.md')]\\njson.dump(out, open('/tmp/x.json','w'))\\nEOF
f={B}/raw/x.md; d=/tmp; f=$d/y; rm $f
cd {B} && bin/a-helper-added-later raw/x.md
cd {B} && bash tests/a-test-added-later.sh raw
cd {B}/scripts && sha256sum * 2>&1
cd {B}/scripts && ls >&2
cd {B}/raw && ls 2>&1
cd {B}/wiki && ls 2>&1
cd {B}/scripts && sha256sum *
cd {B}/scripts && ls 2>/dev/null
sha256sum {B}/scripts/* 2>&1
cd {B} && ls wiki 2>&1
cd {B}/raw && ls 3>&2
cd {B}/raw && ls 2>&-
cd {B}/raw && ls 1>&2-
cd {B}/wiki && ls >&- 2>&1
cd {B}/raw && fd=2 && ls >&$fd
cd {B}/raw && fd=1 && ls 2>&$fd-
cd $HOME/mnt/second-brain/scripts && sha256sum * 2>&1

"""
for cmd in each(OK):
    allowed("allowed: " + cmd, pre(cmd, sid=new())); 
    code, err = post(cmd, sid=new())
    if code and "scripts/check-captures" not in err: bad("after: " + cmd, f"exit {code} {err}")
for cmd in each(OK.replace(B, V)):
    allowed("elsewhere, allowed: " + cmd, pre(cmd, sid=new()))
SPACED_OK = f"""
ls "{S}/raw" "{S}/wiki"
cd "{S}" && git log --oneline -3
set -o noclobber; cat > "{S}/raw/note-x-2026-11-24.md" <<'EOF'\\n---\\ntitle: "X"\\ndate: 2026-11-24\\nproject: retirement\\nsource: cowork-conversation\\n---\\n\\nBody.\\nEOF
cp -n "/tmp/a b.pdf" "{S}/raw/a b.pdf"
echo x > "{S}/projects/retirement/content/README.md"
echo x > "{S}/projects/retirement/INSTRUCTIONS.md"
rm "/Users/someone/Documents/My Old Stuff/brain/raw/x.md"
rm "/Users/someone/Documents/My second-brain/raw/x.md"
rm ~/mnt/retirement/content/second-brain/raw/x.md
git -C ~/mnt/retirement/content/second-brain reset --hard
"""
for cmd in each(SPACED_OK):
    allowed("spaced, allowed: " + cmd, pre(cmd, sid=new()))
s = held()
allowed("spaced, filing", pre(f'echo x > "{S}/wiki/x.md"', sid=s))
# The folder's names are one list (#93): a name added to it is the rethread folder's too.
import brain
was = brain.NAMES
brain.NAMES = was + ("next-brain",)
try:
    refused("a name added to the list", pre("rm '/Users/someone/Documents/next-brain/raw/x.md'", sid=new()), "raw/")
    refused("a name added to the list, mounted", pre("rm ~/mnt/next-brain/raw/x.md", sid=new()), "raw/")
finally:
    brain.NAMES = was
# A rethread folder is named rethread or rethread-<suffix>, or, set up before the
# rename, second-brain or second-brain-<suffix> (#126), in any case, and the
# outermost such folder in a path is the root.
for cmd in ("rm /Users/someone/rethread/raw/x.md", "rm ~/mnt/rethread-work/raw/x.md",
            "rm '/Users/someone/Notes/Rethread-Studio/wiki/x.md'", "rm /Users/someone/rethread-a/archive/x.md",
            'rm "/Users/someone/Documents/second-brain-old/raw/x.md"', "rm ~/mnt/second-brain-work/raw/x.md",
            "rm '/Users/someone/Notes/Second-Brain-Studio/wiki/x.md'", "rm -rf /Users/someone/second-brain-a",
            "rm /Users/someone/second-brain-a/archive/x.md"):
    refused("a suffixed name: " + cmd, pre(cmd, sid=new()))
for cmd in ("rm /Users/someone/second-brain-/raw/x.md", "rm /Users/someone/second-brainy/raw/x.md",
            "rm '/Users/someone/my-second-brain-work/raw/x.md'", "rm /Users/someone/second-brain-a/old/second-brain/raw/x.md",
            "rm /Users/someone/rethread-/raw/x.md", "rm /Users/someone/rethreads/raw/x.md",
            "rm /Users/someone/rethread-a/old/second-brain/raw/x.md"):
    allowed("not a rethread folder's raw/: " + cmd, pre(cmd, sid=new()))
assert brain.named("rethread") and brain.named("Rethread-work") and not brain.named("rethread-"), "brain.named"
assert brain.named("second-brain-work") and brain.named("Second-Brain") and not brain.named("second-brain-"), "brain.named"
p = new(); lock = f"cd {B} && bin/filing lock a"
refused("as Cowork runs it", pre(f"rm {B}/raw/x.md", sid=p, process=True), "raw/")
allowed("as Cowork runs it, reading", pre(f"ls {B}/raw", sid=p, process=True))
allowed("as Cowork runs it, after a lock", post(lock, sid=p, process=True)); allowed("the lock is kept between runs", pre(w, sid=p, process=True))
allowed("commit to content", commit(f"{M}/projects/retirement/content/a.md", "~/mnt/retirement/a.png", f"{M}/sources/a.md", "/Users/someone/dev/other/AGENTS.md", "~/mnt/other/README.md"))
allowed("delete permission", run("PreToolUse", "mcp__remote-devices__device_request_delete_permission", {"paths": [M]}))
allowed("a reading tool", run("PreToolUse", "mcp__remote-devices__device_read_file", {"path": f"{M}/raw/x.md"}))
for tool, i in (("Write", {"file_path": f"{M}/raw/x.md"}), ("Edit", {"file_path": f"{M}/wiki/x.md"}), ("Bash", {"command": f"rm {M}/raw/x.md"})):
    allowed(f"{tool} is not Cowork's Mac tool", run("PreToolUse", tool, i))
for raw in ("", "not json", "[]", '{"tool_name": 3}', '{"tool_name": "%s", "tool_input": {"command": 7}}' % BASH, '{"tool_name": "%s"}' % COMMIT):
    allowed("odd input: " + raw, run("PreToolUse", "", {}, raw=raw))
allowed("no place to keep state", pre(f"ls {B}", env={"HOUSE_RULES_STATE": "/dev/null/x"}))

# 6. The folder's scripts/ takes only a byte-for-byte copy of the plugin's (#125).
SRC = hook.parent.parent / "scripts"
SHIPPED = sorted(f.name for f in SRC.iterdir() if f.is_file())
def text(name): return (SRC / name).read_text()
def copied(name, body=None, into=None, temp=None, quote="'X'"):
    """The command AGENTS.md (Scripts) says a session copies one file with: a temporary name, renamed into place."""
    body, into, temp = text(name) if body is None else body, into or name, temp or f".{name}.$$"
    return f"cd {B} && mkdir -p scripts && cat > scripts/{temp} <<{quote} && mv -f scripts/{temp} scripts/{into}\n{body}X\n"
if "VERSION" not in SHIPPED or "filing" not in SHIPPED: bad("the plugin's scripts", SHIPPED)
# A heredoc's body ends in a newline, so a script that doesn't could never be copied in Cowork.
for name in SHIPPED:
    if not (SRC / name).read_bytes().endswith(b"\n"): bad("a shipped script Cowork can't copy", f"scripts/{name} doesn't end in a newline")
for name in SHIPPED:
    allowed("an identical copy of " + name, pre(copied(name)))
allowed("the whole copy in one command", pre(f"cd {B} && mkdir -p scripts" + "".join(
    f" && cat > scripts/.{n}.$$ <<'X' && mv -f scripts/.{n}.$$ scripts/{n}" for n in SHIPPED) + "\n" + "".join(text(n) + "X\n" for n in SHIPPED)))
allowed("written in place", pre(f"cat > {B}/scripts/VERSION <<'X'\n{text('VERSION')}X\n"))
allowed("a copy that sends its errors to its output", pre(f"cat > {B}/scripts/VERSION 2>&1 <<'X'\n{text('VERSION')}X\n"))
allowed("a copy, after a cd, that sends its errors to its output", pre(copied("filing").replace("cat > ", "cat 2>&1 > ", 1)))
allowed("a copy that closes its errors", pre(f"cat > {B}/scripts/VERSION 2>&- <<'X'\n{text('VERSION')}X\n"))
allowed("making the folder", pre(f"mkdir -p {B}/scripts"))
staged = pathlib.Path(TMP.name) / "staged"; staged.write_bytes((SRC / "filing").read_bytes())
allowed("Cowork's copy tool, the plugin's bytes", commit(f"{M}/scripts/filing", staged=staged))
changed = pathlib.Path(TMP.name) / "changed"; changed.write_text(text("filing") + "# mine\n")
SCRIPTS_REFUSED = [
    ("a changed copy", copied("filing", text("filing") + "# mine\n")),
    ("a stamp that isn't the plugin's", copied("VERSION", "0.0.1\n")),
    ("a script the plugin doesn't carry", copied("filing", into="notmine")),
    ("one file's bytes under another's name", copied("filing", into="next-steps")),
    ("an unquoted heredoc, which the shell expands", copied("backup", quote="X")),
    ("the temporary file alone", f"cd {B} && cat > scripts/.filing.tmp <<'X'\n{text('filing')}X\n"),
    ("the rename alone", f"cd {B} && mv -f scripts/.filing.tmp scripts/filing"),
    ("a delete", f"rm {B}/scripts/filing"),
    ("a copy, then its delete", copied("filing") + f"rm {B}/scripts/filing\n"),
    ("any bytes, then their temporary file removed", f"cd {B} && cat > scripts/.x.$$ <<'X' && rm scripts/.x.$$\nmine\nX\n"),
    ("a temporary file moved out of the copy", f"cd {B} && cat > scripts/.x.$$ <<'X' && mv scripts/.x.$$ /tmp/x\nmine\nX\n"),
    ("a wrong stamp, then the right one that may not be written", f"cd {B} && cat > scripts/VERSION <<'X'\n9.9.9\nX\nfalse && cat > scripts/VERSION <<'X'\n{text('VERSION')}X\n"),
    ("the right stamp only if the wrong one failed", f"cd {B} && cat > scripts/VERSION <<'X' || cat > scripts/VERSION <<'Y'\n9.9.9\nX\n{text('VERSION')}Y\n"),
    ("the right stamp inside an if", f"cd {B} && cat > scripts/VERSION <<'X'\n9.9.9\nX\nif false; then cat > scripts/VERSION <<'X'\n{text('VERSION')}X\nfi"),
    ("a heredoc cat never reads", f"cd {B} && cat > scripts/VERSION <<'X' </dev/null\n{text('VERSION')}X\n"),
    ("a heredoc cat writes to its error", f"cd {B} && cat 2> scripts/VERSION <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output is moved to its error", f"cat > {B}/scripts/VERSION 1>&2 <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output is closed", f"cat > {B}/scripts/VERSION >&- <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output goes to another descriptor", f"cat > {B}/scripts/VERSION >&3 <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output is moved away and closed", f"cat > {B}/scripts/VERSION 3>&1- <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output, zero-padded, is moved to its error", f"cat > {B}/scripts/VERSION 01>&2 <<'X'\n{text('VERSION')}X\n"),
    ("a copy whose output is moved by a redirect after a digit bash doesn't read", f"cat > {B}/scripts/VERSION ١>&2 <<'X'\n{text('VERSION')}X\n"),
    ("a rename that may not replace", f"cd {B} && cat > scripts/.f.$$ <<'X' && mv -n scripts/.f.$$ scripts/VERSION\n{text('VERSION')}X\n"),
    ("a backslash-newline the heredoc keeps", f"cd {B} && cat > scripts/VERSION <<'X'\n\\\n{text('VERSION')}X\n"),
    ("a rename", f"mv {B}/scripts/filing {B}/scripts/filing.old"),
    ("a copy from elsewhere on the Mac", f"cp /tmp/filing {B}/scripts/filing"),
    ("an edit", f"sed -i 's/a/b/' {B}/scripts/filing"),
    ("an append", f"echo x >> {B}/scripts/VERSION"),
    ("a mode change", f"chmod +x {B}/scripts/filing"),
    ("a script writing it", f"python3 -c \"open('{M}/scripts/filing','w').write('x')\""),
]
for label, cmd in SCRIPTS_REFUSED:
    refused("scripts/: " + label, pre(cmd, sid=new()), "only copy the plugin's scripts")
for label, got in (("Cowork's copy tool, changed bytes", commit(f"{M}/scripts/filing", staged=changed, sid=new())),
                   ("Cowork's copy tool, bytes it can't read", commit(f"{M}/scripts/filing", staged=pathlib.Path(TMP.name) / "none", sid=new())),
                   ("Cowork's copy tool, a name the plugin doesn't carry", commit(f"{M}/scripts/notmine", staged=staged, sid=new())),
                   ("Cowork's copy tool, the plugin's bytes and other bytes to one path", run("PreToolUse", COMMIT, {"files": [
                       {"fileUuid": "u", "stagedPath": str(staged), "devicePath": f"{M}/scripts/filing"},
                       {"fileUuid": "v", "stagedPath": str(changed), "devicePath": f"{M}/scripts/filing"}]}, sid=new()))):
    refused("scripts/: " + label, got, "only copy the plugin's scripts")

# 4. A capture is checked before it is written.
def cap(name, text, how="set -o noclobber; cat > {p} <<'EOF'\n{t}EOF\n", b=B): return how.format(p=f"{b}/raw/{name}", t=text)
good = cap("note-x-2026-11-24.md", GOOD)
allowed("a good capture", pre(good)); allowed("nothing to say after it", post(good))
s = new(); broken = cap("note-x-2026-11-24.md", GOOD.replace("project: retirement\n", ""))
refused("a capture with no project", pre(broken, sid=s), "missing project", "note-x-2026-11-24.md")
allowed("told once, it isn't stopped", pre(broken, sid=s)); allowed("corrected", pre(good, sid=s))
refused("no header", pre(cap("note-x-2026-11-24.md", "hello\n"), sid=new()), "no valid header")
refused("a bad date", pre(cap("note-x-today.md", GOOD), sid=new()), "date")
refused("a messy name", pre(cap("note-Final-x-2026-11-24.md", GOOD), sid=new()), "slugify")
refused("in the rethread folder's own folder", pre(f"cd {B} && set -C && cat > raw/note-x-2026-11-24.md <<EOF\nhello\nEOF", sid=new()), "no valid header")
allowed("not a capture", pre(cap("thoughts.md", "hello\n"), sid=new()))
allowed("what is beside it can't be seen, so isn't judged", pre(cap("file-x-2026-11-24.md", '---\ntitle: "X"\nfile: x.pdf\ncaptured: 2026-11-24\nsource: file\nwhy: "y"\n---\n'), sid=new()))
for c in (f"cp -n /tmp/note-x-2026-11-24.md {B}/raw/note-x-2026-11-24.md", f"cp -n /tmp/note-x-2026-11-24.md {B}/raw/", f"mv -n /tmp/note-x-2026-11-24.md {B}/raw",
          f"cd {B}/raw && cp -n /tmp/note-x-2026-11-24.md ."):
    allowed("text it can't see: " + c, pre(c)); code, err = post(c)
    if code != 2 or "python3 scripts/check-captures raw" not in err: bad("a capture it can't read is checked on the Mac: " + c, f"exit {code} {err}")
    # What it names, a plugin-only install has (#14): the plugin's own scripts/, copied to the rethread folder.
    for named in re.findall(r"\b(?:tests|bin|scripts)/[\w.-]+", err):
        if not named.startswith("scripts/") or not (hook.parent.parent / named).is_file() or named[8:] not in brain.SCRIPTS:
            bad("after a save it can't read, it names only what the plugin ships: " + c, named)
    if "AGENTS.md" not in err or "Scripts" not in err: bad("it says to make the copy first: " + c, err)
# 7. A curator in Claude Code (#171): judged once curate has marked the session, with Cowork's reasons.
MARK = ": rethread curator retirement"
def ccall(event, tool, given, sid, cwd="/Users/someone/dev/app", **k): return run(event, tool, given, sid=sid, cwd=cwd, **k)
def cbash(cmd, sid, event="PreToolUse", **k): return ccall(event, "Bash", {"command": cmd}, sid, **k)
def marked():
    s = new(); allowed("the mark", cbash(MARK, s, "PostToolUse")); return s
W = "Refused by"
u = new()
for tool, i in (("Bash", {"command": f"rm {M}/raw/x.md"}), ("Write", {"file_path": f"{M}/raw/x.md", "content": "x"}),
                ("Edit", {"file_path": f"{M}/wiki/x.md"}), ("NotebookEdit", {"notebook_path": f"{M}/archive/x.ipynb"})):
    allowed(f"an unmarked Code session: {tool}", ccall("PreToolUse", tool, i, u))
allowed("a mark sent but not yet run marks nothing", cbash(MARK, u))
allowed("so the session is still unmarked", cbash(f"rm {M}/raw/x.md", u))
for c in (f"grep '{MARK}' notes.md", f"echo hi; {MARK}", f"echo '{MARK}'"):
    s = new(); allowed("not the mark: " + c, cbash(c, s, "PostToolUse")); allowed("so unmarked: " + c, cbash(f"rm {M}/raw/x.md", s))
s = new(); allowed("the mark in Cowork's shell on the Mac", pre(MARK, sid=s)); allowed("the mark run in Cowork's shell", post(MARK, sid=s))
allowed("marks no Code session", cbash(f"rm {M}/raw/x.md", s))
c = marked()
for cmd in (f"rm {M}/raw/x.md", f"echo x >> {M}/archive/INDEX.tsv", f"cd {M} && git commit -am x", f"rm {M}/projects/a/INSTRUCTIONS.md"):
    cowork = pre(cmd, sid=new())
    if cbash(cmd, c) != cowork: bad("refused in Code as in Cowork: " + cmd, f"{cbash(cmd, c)} vs {cowork}")
    if cowork[0] != 2: bad("refused in Cowork: " + cmd, cowork)
refused("Bash, judged where it runs", cbash("rm raw/x.md", c, cwd=M), "raw/")
refused("Bash, after cd", cbash(f"cd {M}/wiki && touch x.md", c), "filing lock")
allowed("Bash elsewhere", cbash("rm raw/x.md", c))
allowed("Bash reading", cbash(f"cat {M}/raw/x.md", c, cwd=M))
# The page of open steps (#18): next-steps.html at the root, made by the folder's own script.
allowed("the next steps as a page", cbash(f"cd {M} && python3 scripts/next-steps page", c))
allowed("the next steps as a page, in Cowork", pre(f"cd {B} && python3 scripts/next-steps page", sid=new()))
# A next step is a file in any project's next/ (#52): made at close with noclobber, in another project too, and its
# status edited when the owner closes it. Mac-hosted Cowork's are in section 8.
STEP = "projects/other/next/2026-12-12-a-step.md"
OPEN = f"mkdir -p {{0}}/projects/other/next; set -o noclobber; cat > {{0}}/{STEP} <<'EOF'\n---\nstatus: open\nopened: 2026-12-12\nclosed:\n---\n# a step\nEOF\n"
CLOSE = f"sed -i '' -e 's/^status: open$/status: done/' -e 's/^closed:$/closed: 2026-12-13/' {{0}}/{STEP}"
allowed("a marked curator opens a step in another project's next/", cbash(OPEN.format(M), c))
allowed("a marked curator closes a step there", cbash(CLOSE.format(M), c))
allowed("a marked curator edits a step's file", ccall("PreToolUse", "Edit", {"file_path": f"{M}/{STEP}", "old_string": "status: open", "new_string": "status: done"}, c))
allowed("Cowork opens a step in another project's next/", pre(OPEN.format(B), sid=new()))
allowed("Cowork closes a step there", pre(CLOSE.format(B), sid=new()))
allowed("another session isn't marked", cbash(f"rm {M}/raw/x.md", new()))
refused("Write in raw/ may overwrite", ccall("PreToolUse", "Write", {"file_path": f"{M}/raw/note-x-2026-11-24.md", "content": "x"}, c), "noclobber")
refused("Edit in wiki/ without the lock", ccall("PreToolUse", "Edit", {"file_path": f"{M}/wiki/x.md", "old_string": "a", "new_string": "b"}, c), "filing lock")
refused("NotebookEdit in archive/", ccall("PreToolUse", "NotebookEdit", {"notebook_path": f"{M}/archive/x.ipynb"}, c), "permanent record")
refused("Write to how rethread runs", ccall("PreToolUse", "Write", {"file_path": f"{M}/AGENTS.md", "content": "x"}, c), "how rethread runs")
allowed("Write to a project's content", ccall("PreToolUse", "Write", {"file_path": f"{M}/projects/retirement/content/README.md", "content": "x"}, c))
allowed("Edit outside the rethread folder", ccall("PreToolUse", "Edit", {"file_path": "/Users/someone/dev/app/a.rb"}, c))
allowed("Write a project's instructions by name", ccall("PreToolUse", "Write", {"file_path": f"{M}/projects/retirement/INSTRUCTIONS.md", "content": "x"}, c))
allowed("Write the plugin's own script into scripts/", ccall("PreToolUse", "Write", {"file_path": f"{M}/scripts/VERSION", "content": (hook.parent.parent / "scripts/VERSION").read_text()}, c))
refused("Write another script into scripts/", ccall("PreToolUse", "Write", {"file_path": f"{M}/scripts/VERSION", "content": "0\n"}, c), "only copy the plugin's scripts")
allowed("a new file in raw/, made as save says", cbash(f"set -o noclobber; cat > {M}/raw/note-x-2026-11-24.md <<'EOF'\n{GOOD}EOF\n", c))
refused("a capture is checked", cbash(f"set -o noclobber; cat > {M}/raw/note-x-2026-11-24.md <<'EOF'\nhello\nEOF\n", marked()), "no valid header")
# Curate's own copy of the scripts, by the plugin's copy-scripts, which the hook can read here.
cs = hook.parent.parent / "scripts/copy-scripts"
allowed("the plugin's copy-scripts", cbash(f'bash "{cs}" "{M}"', c))
allowed("the plugin's copy-scripts, relative", cbash(f'bash scripts/copy-scripts "{M}"', c, cwd=str(hook.parent.parent)))
other = pathlib.Path(TMP.name) / "copy-scripts"; other.write_text("rm -rf \"$1\"\n")
refused("another script of that name", cbash(f'bash "{other}" "{M}"', c), "isn't known")
import shutil
beside = pathlib.Path(TMP.name) / "beside"; beside.mkdir(); shutil.copy(cs, beside / "copy-scripts"); (beside / "filing").write_text("x\n")
refused("the plugin's copy-scripts, copied beside other scripts", cbash(f'bash "{beside}/copy-scripts" "{M}"', c), "isn't known")
for dest in (f"{M}/archive", f"{M}/raw", f"{M}/wiki", f"{M}/bin"):
    refused("the plugin's copy-scripts, given a guarded folder: " + dest, cbash(f'bash "{cs}" "{dest}"', c), "isn't known")
for dest in (f"{M}/projects/retirement/content", "/tmp/elsewhere"):
    allowed("the plugin's copy-scripts, given a folder nothing guards: " + dest, cbash(f'bash "{cs}" "{dest}"', c))
refused("the plugin's copy-scripts, given more", cbash(f'bash "{cs}" "{M}" "{M}/archive"', c), "isn't known")
refused("MultiEdit in raw/", ccall("PreToolUse", "MultiEdit", {"file_path": f"{M}/raw/x.md", "edits": []}, c), "raw/")
# Cowork mounts a project's folder at ~/mnt/<name>; on the Mac, a folder there is nobody's project.
mnt = "/Users/someone/mnt/app"
allowed("a folder in ~/mnt on the Mac isn't a project's", cbash("rm INSTRUCTIONS.md", c, cwd=mnt))
allowed("nor named outright", ccall("PreToolUse", "Write", {"file_path": f"{mnt}/INSTRUCTIONS.md", "content": "x"}, c))
refused("in Cowork it still is", pre(f"rm {mnt}/INSTRUCTIONS.md", sid=new()), "INSTRUCTIONS.md")
refused("and a rethread folder in ~/mnt on the Mac is still the rethread folder", cbash("rm raw/x.md", c, cwd="/Users/someone/mnt/second-brain"), "raw/")
leftover = [f.name for f in pathlib.Path(TMP.name).iterdir() if f.name.endswith(".json") is False and f.is_file() and ".json." in f.name]
if leftover: bad("state is written aside and renamed into place", leftover)
# The filing lock, in a Code session, as in Cowork.
f = marked(); lk = f'cd {M} && python3 scripts/filing lock "Claude Code, retirement"'
allowed("the lock", cbash(lk, f)); allowed("the lock taken", cbash(lk, f, "PostToolUse"))
allowed("Edit in wiki/ while filing", ccall("PreToolUse", "Edit", {"file_path": f"{M}/wiki/x.md"}, f))
allowed("archive-file while filing", cbash(f"cd {M} && python3 scripts/archive-file raw/x.md", f))
allowed("unlock", cbash(f'cd {M} && python3 scripts/filing unlock "Claude Code, retirement"', f, "PostToolUse"))
refused("wiki/ again once unlocked", ccall("PreToolUse", "Edit", {"file_path": f"{M}/wiki/x.md"}, f), "filing lock")
# Unmarked, the maintainer files, distills and closes untouched.
mt = new()
for cmd in (f'cd {M} && python3 scripts/filing lock "Claude Code, maintainer"', f"cd {M} && python3 scripts/archive-file raw/x.md",
            f"cd {M} && git mv raw/x.md archive/x.md", f'cd {M} && python3 scripts/next-steps open rethread'):
    allowed("the maintainer: " + cmd, cbash(cmd, mt, cwd="/Users/someone/dev/second-brain"))
allowed("the maintainer edits wiki/", ccall("PreToolUse", "Edit", {"file_path": f"{M}/wiki/x.md"}, mt, cwd=M))
# Where the mark can't be kept, the session is told it isn't guarded.
got_, err = cbash(MARK, new(), "PostToolUse", env={"HOUSE_RULES_STATE": "/dev/null/x"})
if got_ != 2 or "back up" not in err: bad("a mark that can't be kept says so", f"exit {got_} {err}")
# As Claude Code runs it, and an unmarked session pays for no reading.
p = marked()
refused("as Claude Code runs it", cbash(f"rm {M}/raw/x.md", p, process=True), "raw/")
r = subprocess.run([sys.executable, "-I", "-X", "importtime", str(hook), "PreToolUse"], capture_output=True, text=True,
                   input=json.dumps({"session_id": new(), "cwd": "/tmp", "tool_name": "Bash", "tool_input": {"command": "ls"}}),
                   env={**os.environ, "HOUSE_RULES_STATE": TMP.name})
judging = re.findall(r"\| +(reading|brain|capture|shell|pyscript)$", r.stderr, re.M)
if r.returncode or judging: bad("an unmarked Code session imports none of the judging", f"exit {r.returncode}, imports {judging}")
# 8. A Cowork session whose host is the Mac (#24): Claude Code on the Mac, its shell in a VM. Claude Code says so in
# the environment its hooks inherit, from the first call, so it is judged with no mark, as Cowork in the cloud is.
WS = "mcp__workspace__bash"
HOSTED = {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": "1"}
EMPTY = "/private/var/empty"  # the working folder such a call reports, which is not where its shell runs
def wcall(event, tool, given, sid=None, env=HOSTED, cwd=EMPTY, **k):
    # In-process, since the hook reads the environment on each call; one case below runs it as Claude Code would.
    with mock.patch.dict(os.environ, {"CLAUDE_CODE_ENTRYPOINT": "", "CLAUDE_CODE_IS_COWORK": "", **env}):
        return run(event, tool, given, sid=sid or new(), cwd=cwd, **k)
def wbash(cmd, sid=None, event="PreToolUse", **k): return wcall(event, WS, {"command": cmd}, sid, **k)
VERSION = json.loads((hook.parent.parent / ".claude-plugin/plugin.json").read_text())["version"]
VM = "/sessions/brave-vm/mnt/rethread"
refused("Mac-hosted Cowork: setup's guard check", wbash("touch -c wiki/house-rules-check.md"), "the rethread plugin " + VERSION)
refused("Mac-hosted Cowork: the guard check, as Claude Code runs the hook", run("PreToolUse", WS, {"command": "touch -c wiki/house-rules-check.md"},
        sid=new(), cwd=EMPTY, env={**HOSTED}), "the rethread plugin " + VERSION)
allowed("not Mac-hosted Cowork, as Claude Code runs the hook", run("PreToolUse", "Write", {"file_path": "/Users/someone/rethread/raw/x.md", "content": "x"},
        sid=new(), env={"CLAUDE_CODE_ENTRYPOINT": "cli", "CLAUDE_CODE_IS_COWORK": ""}))
refused("Mac-hosted Cowork: the guard check by the VM's path", wbash(f"cd {VM} && touch -c wiki/house-rules-check.md"), "filing lock")
for cmd in each(ALWAYS) + [f"rm {B}/projects/a/INSTRUCTIONS.md", f"cd {B} && git commit -am x", f"echo x >> {B}/archive/INDEX.tsv",
                           f"rm {VM}/raw/x.md", f"cat {B}/raw/x.md", "ls", f"rm /sessions/brave-vm/mnt/app/INSTRUCTIONS.md",
                           f"set -o noclobber; cat > {B}/raw/note-x-2026-11-24.md <<'EOF'\n{GOOD}EOF\n"]:
    cloud, here = pre(cmd, sid=new()), wbash(cmd)
    if cloud[0] != here[0]: bad("Mac-hosted Cowork's shell, judged as Cowork's in the cloud: " + cmd.split("\n")[0], f"{here} vs {cloud}")
# Its own file tools, with the Mac's paths, judged from the first call with no mark, as Cowork's copy to the Mac is.
MP = "/Users/someone/rethread"  # named rethread, as setup names a new one
refused("Mac-hosted Cowork: Write in raw/ may overwrite", wcall("PreToolUse", "Write", {"file_path": f"{MP}/raw/note-x-2026-11-24.md", "content": "x"}), "noclobber")
refused("Mac-hosted Cowork: Edit in wiki/ without the lock", wcall("PreToolUse", "Edit", {"file_path": f"{MP}/wiki/x.md", "old_string": "a", "new_string": "b"}), "filing lock")
refused("Mac-hosted Cowork: MultiEdit in raw/", wcall("PreToolUse", "MultiEdit", {"file_path": f"{MP}/raw/x.md", "edits": []}), "raw/")
refused("Mac-hosted Cowork: NotebookEdit in archive/", wcall("PreToolUse", "NotebookEdit", {"notebook_path": f"{MP}/archive/x.ipynb"}), "permanent record")
refused("Mac-hosted Cowork: Write to how rethread runs", wcall("PreToolUse", "Write", {"file_path": f"{MP}/AGENTS.md", "content": "x"}), "how rethread runs")
refused("Mac-hosted Cowork: Write another script into scripts/", wcall("PreToolUse", "Write", {"file_path": f"{MP}/scripts/VERSION", "content": "0\n"}), "only copy the plugin's scripts")
allowed("Mac-hosted Cowork: opens a step in another project's next/", wbash(OPEN.format(B)))
allowed("Mac-hosted Cowork: closes a step there", wbash(CLOSE.format(B)))
allowed("Mac-hosted Cowork: edits a step's file", wcall("PreToolUse", "Edit", {"file_path": f"{MP}/{STEP}", "old_string": "status: open", "new_string": "status: done"}))
allowed("Mac-hosted Cowork: Write the plugin's own script into scripts/", wcall("PreToolUse", "Write", {"file_path": f"{MP}/scripts/VERSION", "content": text("VERSION")}))
allowed("Mac-hosted Cowork: Write to a project's content", wcall("PreToolUse", "Write", {"file_path": f"{MP}/projects/retirement/content/README.md", "content": "x"}))
allowed("Mac-hosted Cowork: Write a project's instructions by name", wcall("PreToolUse", "Write", {"file_path": f"{MP}/projects/retirement/INSTRUCTIONS.md", "content": "x"}))
allowed("Mac-hosted Cowork: Edit outside the rethread folder", wcall("PreToolUse", "Edit", {"file_path": "/Users/someone/Documents/a.md"}))
for path in (f"{MP}/raw/note-x-2026-11-24.md", f"{MP}/wiki/x.md", f"{MP}/archive/x.md", f"{MP}/projects/retirement/content/a.md"):
    cloud, here = commit(path, sid=new()), wcall("PreToolUse", "Write", {"file_path": path, "content": "x"})
    if cloud[0] != here[0]: bad("Mac-hosted Cowork's Write, judged as Cowork's copy to the Mac: " + path, f"{here} vs {cloud}")
# The filing lock, taken in its shell, lets its own file tools file.
f = new(); lk = f'cd {VM} && python3 scripts/filing lock "Cowork, Intake"'
allowed("Mac-hosted Cowork: the lock", wbash(lk, f)); allowed("Mac-hosted Cowork: the lock taken", wbash(lk, f, "PostToolUse"))
allowed("Mac-hosted Cowork: Edit in wiki/ while filing", wcall("PreToolUse", "Edit", {"file_path": f"{MP}/wiki/x.md"}, f))
allowed("Mac-hosted Cowork: touch in wiki/ while filing", wbash(f"cd {VM} && touch -c wiki/house-rules-check.md", f))
allowed("Mac-hosted Cowork: unlock", wbash(f'cd {VM} && python3 scripts/filing unlock "Cowork, Intake"', f, "PostToolUse"))
refused("Mac-hosted Cowork: wiki/ again once unlocked", wcall("PreToolUse", "Edit", {"file_path": f"{MP}/wiki/x.md"}, f), "filing lock")
# Only that pair says so: any other Claude Code session is as it was, unmarked and let through.
for label, env in (("Cowork, no entrypoint", {"CLAUDE_CODE_IS_COWORK": "1"}),
                   ("the CLI", {"CLAUDE_CODE_ENTRYPOINT": "cli", "CLAUDE_CODE_IS_COWORK": "1"}),
                   ("local-agent, not Cowork", {"CLAUDE_CODE_ENTRYPOINT": "local-agent"}),
                   ("local-agent, Cowork 0", {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": "0"}),
                   ("local-agent, Cowork false", {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": "false"})):
    for tool, given in (("Write", {"file_path": f"{MP}/raw/x.md", "content": "x"}), ("Bash", {"command": f"rm {MP}/raw/x.md"}),
                        (WS, {"command": f"rm {VM}/raw/x.md"})):
        allowed(f"not Mac-hosted Cowork ({label}): {tool}", wcall("PreToolUse", tool, given, env=env))
PY
)"
report "every call is refused or let through as the house rules say" "$cases"

# --- the hooks as the plugin ships them ------------------------------------------
# Each command in hooks.json, run by a shell as a session's would be. `python3`
# exits 2, which refuses, when it can't open its script (#107), so what becomes of
# a missing one is the command's to say and the cases above can't see it.
shipped="$(python3 -I - "$REPO/$PLUGIN" <<'PY' 2>&1
import json, os, pathlib, shutil, subprocess, sys, tempfile
source = pathlib.Path(sys.argv[1])
TMP = tempfile.TemporaryDirectory()
tmp = pathlib.Path(TMP.name)
hooks = json.loads((source / "hooks/hooks.json").read_text())["hooks"]
SCRIPTS = {"house_rules.py": "the house rules", "instructions_line.py": "the Instructions check"}
# Each hook's command, with the script it runs and the key of what it is given below.
commands = [(event, h["command"], script, event if script == "house_rules.py" else "Instructions")
            for event, groups in hooks.items() for g in groups for h in g["hooks"]
            for script in SCRIPTS if f"/hooks/{script}" in h["command"]]
shells = [s for s in map(shutil.which, ("sh", "bash", "zsh", "dash")) if s]
(tmp / "no python3").mkdir()

def plugin(name, broken=None, text=None):
    """A copy of the plugin, in a folder with a space in its path: one file rewritten, or removed if there is no text."""
    folder = tmp / "a plugin" / name
    shutil.copytree(source, folder, ignore=shutil.ignore_patterns("__pycache__"))
    if broken:
        f = folder / "hooks" / broken
        f.unlink() if text is None else f.write_text(text)
    return folder

MAC = {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": "1"}  # a Cowork session whose host is the Mac
def run(shell, event, command, call, root, path=None):
    tool, given, extra = call
    env = {**os.environ, "HOUSE_RULES_STATE": str(tmp / "state"), **extra}
    env.pop("CLAUDE_PLUGIN_ROOT", None)
    if root: env["CLAUDE_PLUGIN_ROOT"] = str(root)
    if path: env["PATH"] = str(path)
    data = json.dumps({"session_id": "s", "hook_event_name": event, "cwd": "/home/claude",
        "tool_name": tool, "tool_input": given})
    r = subprocess.run([shell, "-c", command], input=data, capture_output=True, text=True, env=env, cwd=tmp)
    return r.returncode, r.stdout, r.stderr

B = "~/mnt/second-brain"
def bash(command): return ("mcp__remote-devices__device_bash", {"command": command}, {})
def read(path): return ("Read", {"file_path": path}, MAC)
# What each hook is given that it refuses or tells, a part of the reason it gives, and an ordinary call.
SAYS = {"PreToolUse": (bash(f"rm {B}/raw/x.md"), "Refused by the house rules (the rethread plugin", bash(f"ls {B}/raw")),
        "PostToolUse": (bash(f"cp -n /tmp/note-x-2026-11-24.md {B}/raw/"), "python3 scripts/check-captures raw", bash(f"ls {B}/raw")),
        "Instructions": (read("/mnt/skills/plugin-files/rethread/rules/AGENTS.md"), "Refused by the rethread plugin",
                         read("/Users/x/notes.md"))}
whole = plugin("whole")
def broken(script):
    """A state, the plugin's folder in it, the PATH, and whether its hook says nothing at all."""
    name = script.split(".")[0]
    states = [("its folder gone", tmp / "gone", None, True),
              ("its root unset", None, None, True),
              ("its script gone", plugin(f"{name} no script", script), None, True),
              ("a syntax error", plugin(f"{name} syntax error", script, "def (\n"), None, False),
              ("a crash", plugin(f"{name} crash", script, "raise RuntimeError\n"), None, False),
              ("a missing module", plugin(f"{name} no sibling", "brain.py" if script == "house_rules.py" else "house_rules.py"), None, False),
              ("no python3", whole, tmp / "no python3", False)]
    if os.geteuid():  # root can read anything
        closed = plugin(f"{name} unreadable")
        (closed / "hooks" / script).chmod(0)
        states.append(("its script unreadable", closed, None, True))
    return states
BROKEN = {script: broken(script) for script in SCRIPTS}
def bad(label, why): print(f"{label}\n     {why}")
if {k for *_, k in commands} != set(SAYS) or not shells: bad("the hooks to run", f"{commands} in {shells}")
for shell in shells:
    for event, command, script, key in commands:
        where = f"{SCRIPTS[script]}, {event} in {os.path.basename(shell)}, "
        call, reason, ordinary = SAYS[key]
        code, out, err = run(shell, event, command, call, whole)
        if code != 2 or reason not in err: bad(where + "the plugin whole: not refused", f"exit {code} {out}{err}".strip())
        if (got := run(shell, event, command, ordinary, whole)) != (0, "", ""): bad(where + "the plugin whole: an ordinary call", got)
        for state, root, path, silent in BROKEN[script]:
            code, out, err = run(shell, event, command, call, root, path)
            # Exit 2 refuses, and so can what a hook prints.
            if code == 2 or out or (silent and (code or err)): bad(where + state, f"exit {code} {out}{err}".strip())
PY
)"
report "run as shipped, the hooks refuse what they should, and a broken one lets the call go ahead" "$shipped"

# --- what the files say -----------------------------------------------------------
recipe=plugins/rethread/rules/prompts/adding-a-project.md
has "$recipe" "setting up a project says the guard comes with the plugin" "come with the \`rethread\` plugin"
has "$recipe" "setting up a project says where the guard is described" "plugins/rethread/hooks/README.md"
has plugins/rethread/README.md "setting up installs one plugin" "Its hooks are the house rules, which guard your rethread folder, so there is nothing else to install"
has "$recipe" "the final check confirms it is active" "touch -c"
has plugins/rethread/rules/AGENTS.md "Cowork is told what the refusals are" "house rules"
has plugins/rethread/skills/converse/SKILL.md "the converse skill says how to create a file in Cowork" "set -o noclobber"
# Nothing still says they never act in Claude Code (#171).
said="$(git -C "$REPO" grep -n -i -E "nothing here runs in a Claude Code session|in Claude Code nothing does|don't act in Claude Code|in Claude Code \\(where they don't act\\)|act only on Cowork's tools for the Mac\\.|act only in Cowork's|no Claude Code session ever runs" -- plugins .claude-plugin 2>/dev/null; true)"
if [ -z "$said" ]; then pass "nothing that ships says the house rules never act in Claude Code"
else fail "nothing that ships says the house rules never act in Claude Code" "$(head -3 <<<"$said")"; fi
has plugins/rethread/hooks/README.md "the hooks README says which Code sessions they judge" "judge only one the \`curate\` skill has made a project's curator"
has plugins/rethread/skills/converse/SKILL.md "the converse skill says how a Code curator creates a file" "or a project's curator in Claude Code, create a file in \`raw/\`"
if [ -e "$REPO/plugins/cowork-probe" ] || git -C "$REPO" grep -q 'cowork-probe' -- plugins .claude-plugin; then
  fail "the probe it replaces ships no more" "cowork-probe is still in plugins/ or the marketplace"
else pass "the probe it replaces ships no more"; fi

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
