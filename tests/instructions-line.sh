#!/usr/bin/env bash
# Checks the rethread plugin's hook for a project's Instructions line (#39,
# plugins/rethread/hooks/instructions_line.py): in a Cowork session whose host is
# the Mac, a read of the cloud host's place for the shared rules, which only an
# earlier line names, is refused with a reason that says the plugin is installed
# and gives the owner the current line to paste. Every other call, and every other
# session, is let through, saying nothing.
# Guards: what an install receives: the rethread plugin's Instructions-line hook.
#
#   tests/instructions-line.sh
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

cases="$(python3 -I - "$REPO" "$PLUGIN" <<'PY' 2>&1
import json, os, pathlib, re, shutil, subprocess, sys, tempfile
repo = pathlib.Path(sys.argv[1]); root = repo / sys.argv[2]
script = root / "hooks/instructions_line.py"
def bad(label, why): print(f"{label}\n     {why}")

# --- hooks.json ------------------------------------------------------------------
hooks = json.loads((root / "hooks/hooks.json").read_text())["hooks"]
ours = {e: [g for g in gs if any("/hooks/instructions_line.py" in h["command"] for h in g["hooks"])] for e, gs in hooks.items()}
if [e for e, gs in ours.items() if gs] != ["PreToolUse"]:
    bad("it runs before a call only", {e: len(gs) for e, gs in ours.items()})
names = {n for g in ours.get("PreToolUse", []) for n in g["matcher"].split("|")}
if names != {"Read", "Glob", "Grep", "mcp__workspace__bash"}:
    bad("it hooks Read, Glob, Grep and the shell of a Mac-hosted Cowork session", sorted(names))

# --- the current line, from step 4 -------------------------------------------------
text = (repo / "plugins/rethread/rules/prompts/adding-a-project.md").read_text()
after = text.split("**Instructions:**", 1)[1]
line = next(l.strip()[2:] for l in after.splitlines() if l.strip().startswith("> "))
version = json.loads((root / ".claude-plugin/plugin.json").read_text())["version"]

MAC = {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": "1"}
def run(tool, given, env=MAC, data=None, path=script):
    e = {k: v for k, v in os.environ.items() if not k.startswith("CLAUDE_CODE_")}
    e.update(env)
    data = data if data is not None else json.dumps({"session_id": "s", "hook_event_name": "PreToolUse",
                                                       "tool_name": tool, "tool_input": given})
    r = subprocess.run([sys.executable, "-I", str(path)], input=data, capture_output=True, text=True, env=e)
    return r.returncode, r.stdout, r.stderr

AGENTS = "/mnt/skills/plugin-files/rethread/rules/AGENTS.md"
REFUSED = [("a Read of the cloud host's rules", "Read", {"file_path": AGENTS}),
           ("a Read of them under the plugin's old name", "Read", {"file_path": "/mnt/skills/plugin-files/second-brain/rules/AGENTS.md"}),
           ("cat in the shell", "mcp__workspace__bash", {"command": f"cat {AGENTS}"}),
           ("a Glob there", "Glob", {"pattern": "*.md", "path": "/mnt/skills/plugin-files/rethread/rules"}),
           ("the folder, then &&", "mcp__workspace__bash", {"command": "ls /mnt/skills/plugin-files/rethread/rules && cat x"}),
           ("the folder in quotes", "mcp__workspace__bash", {"command": 'cat "/mnt/skills/plugin-files/rethread/rules"/AGENTS.md'})]
# What would open the folder, however the command gets there: a file searched, a Grep's path, a redirect, another
# shell, a cd, a command substitution, a Glob's absolute pattern.
RULES = "/mnt/skills/plugin-files/rethread/rules"
REFUSED += [(f"shell {c!r}", "mcp__workspace__bash", {"command": c}) for c in (
    f"grep -n x {AGENTS}", f"cat < {AGENTS}", f"bash -c 'cat {AGENTS}'", f"cd {RULES} && cat AGENTS.md",
    f"cat $(ls {RULES})", f"echo $(cat {AGENTS})", f"grep -f {AGENTS} x.md", f"grep -e x -- {AGENTS}",
    f"FOO=1 timeout 5 cat {AGENTS}", f"git -C {RULES} log", f"R={RULES}; cat $R/AGENTS.md", f'R={AGENTS} cat "$R"',
    f"rg --files {RULES}", f"bash <<'EOF'\ncat {AGENTS}\nEOF", f'bash <<< "cat {AGENTS}"')]
REFUSED += [("a Grep whose path is there", "Grep", {"pattern": "x", "path": RULES}),
            ("a Glob whose pattern is there", "Glob", {"pattern": f"{RULES}/*.md"})]
# Either way the reason goes: an earlier Instructions line, or a project's own INSTRUCTIONS.md made from the
# template before #27; the session sees which.
SAYS = ("out of date", "read-first", "rethread plugin {version}", "{line}", "don't say the rethread plugin isn't installed",
        "Markdown formatting, quote style and spacing aside", "this project's own INSTRUCTIONS.md",
        "names a place for the shared rules the plugin no longer uses", "step 9's check")
for label, tool, given in REFUSED:
    code, out, err = run(tool, given)
    if code != 2:
        bad(f"Mac-hosted Cowork, {label}: refused", f"exit {code} {out}{err}".strip()); continue
    for want in (w.format(version=version, line=line) for w in SAYS):
        if want not in err: bad(f"Mac-hosted Cowork, {label}: the reason says {want[:40]!r}", err)

LET = [("Mac-hosted Cowork, an ordinary Read", "Read", {"file_path": "/Users/x/notes.md"}, MAC),
       ("Mac-hosted Cowork, the plugin's rules where a Mac keeps them", "Read",
        {"file_path": "/Users/x/.claude/plugins/cache/m/rethread/1.0.0/rules/AGENTS.md"}, MAC),
       ("Mac-hosted Cowork, another plugin's files there", "Read", {"file_path": "/mnt/skills/plugin-files/other/rules/x.md"}, MAC),
       ("Mac-hosted Cowork, a folder named rules-old", "Read", {"file_path": "/mnt/skills/plugin-files/rethread/rules-old/x.md"}, MAC),
       ("Mac-hosted Cowork, a folder named rulesx", "mcp__workspace__bash", {"command": "ls /mnt/skills/plugin-files/rethread/rulesx"}, MAC),
       ("the CLI", "Read", {"file_path": AGENTS}, {"CLAUDE_CODE_ENTRYPOINT": "cli", "CLAUDE_CODE_IS_COWORK": "1"}),
       ("local-agent, not Cowork", "Read", {"file_path": AGENTS}, {"CLAUDE_CODE_ENTRYPOINT": "local-agent", "CLAUDE_CODE_IS_COWORK": ""}),
       ("no environment at all", "Read", {"file_path": AGENTS}, {})]
# The path only named, as text to search for, print or commit, opens nothing there; nor does a command the shell
# couldn't read either.
LET += [("Mac-hosted Cowork, a Grep for the path", "Grep", {"pattern": RULES, "path": "projects"}, MAC)]
LET += [(f"Mac-hosted Cowork, shell {c!r}", "mcp__workspace__bash", {"command": c}, MAC) for c in (
    f"grep -rn {RULES} projects/", f"grep -e {RULES} -n x.md", f"grep -e{RULES} x.md", f"grep --regexp={RULES} x.md",
    f"grep -nA3 {RULES} x.md", f"grep -m 2 {RULES} x.md", f"rg '{RULES}' .", f"rg -g '*.md' -t md {RULES} .",
    f"git grep -n {RULES}", f"echo {RULES}", f"printf '%s\\n' {RULES}", f"cat <<'EOF'\n{AGENTS}\nEOF",
    f"cat <<< {AGENTS}", f'git commit -m "{RULES}"', f'git commit -am "{RULES}"', f"bash -c 'grep -n {RULES} x.md'",
    f"cat '{AGENTS}")]
for label, tool, given, env in LET:
    if (got := run(tool, given, env)) != (0, "", ""): bad(f"{label}: let through, saying nothing", got)
for label, data in (("malformed JSON", "{not json"), ("no tool_input", '{"tool_name": "Read"}'), ("a list", "[]")):
    if (code := run("", {}, data=data)[0]) != 0: bad(f"Mac-hosted Cowork, {label}: let through", f"exit {code}")

# --- without the recipe, it names where the line is -------------------------------
with tempfile.TemporaryDirectory() as tmp:
    copy = pathlib.Path(tmp) / "a plugin"
    shutil.copytree(root, copy, ignore=shutil.ignore_patterns("__pycache__"))
    (copy / "rules/prompts/adding-a-project.md").unlink()
    code, out, err = run("Read", {"file_path": AGENTS}, path=copy / "hooks/instructions_line.py")
    if code != 2 or "step 4 of the plugin's rules/prompts/adding-a-project.md" not in err:
        bad("with no recipe to read the line from, the reason names where it is", f"exit {code} {err}")
    # Run as shipped, by a shell: refused in Mac-hosted Cowork, silent elsewhere, and silent with its script gone.
    [command] = [h["command"] for g in ours["PreToolUse"] for h in g["hooks"]]
    shutil.copy(root / "rules/prompts/adding-a-project.md", copy / "rules/prompts/adding-a-project.md")
    def shell(env, plugin):
        e = {k: v for k, v in os.environ.items() if not k.startswith("CLAUDE_CODE_")}
        e.update(env, CLAUDE_PLUGIN_ROOT=str(plugin))
        data = json.dumps({"tool_name": "Read", "tool_input": {"file_path": AGENTS}})
        r = subprocess.run(["sh", "-c", command], input=data, capture_output=True, text=True, env=e)
        return r.returncode, r.stdout, r.stderr
    code, out, err = shell(MAC, copy)
    if code != 2 or line not in err: bad("as shipped, Mac-hosted Cowork: refused", f"exit {code} {err}")
    if (got := shell({"CLAUDE_CODE_ENTRYPOINT": "cli"}, copy)) != (0, "", ""): bad("as shipped, the CLI: silent", got)
    (copy / "hooks/instructions_line.py").unlink()
    if (got := shell(MAC, copy)) != (0, "", ""): bad("as shipped, its script gone: silent", got)
    (copy / "hooks/house_rules.py").write_text("raise RuntimeError\n")
    shutil.copy(script, copy / "hooks/instructions_line.py")
    if (code := shell(MAC, copy)[0]) != 0: bad("as shipped, house_rules.py broken: let through", f"exit {code}")
PY
)"
report "a Mac-hosted Cowork session sent to the cloud host's rules is told to paste the current line, and nothing else is" "$cases"

echo
[ "$fails" -eq 0 ] && { echo "all passed"; exit 0; } || { echo "$fails failed"; exit 1; }
