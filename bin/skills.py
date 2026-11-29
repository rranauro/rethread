"""Report whether installed copies of the rethread folder's own skills match their masters.

    python3 bin/skills.py [<repo> [<brain-folder>]]

<repo> holds the plugin's skills and the `repo` masters (rethread's repository,
by default this script's), and <brain-folder> the projects that declare skills
(by default <repo>, as in a test's throwaway brain): bin/brain skills passes the
rethread folder that bin/brain where names (#140).

Each plugin the marketplace lists (bin/listing.py), Rethread's and each add-on,
carries its skills to every project that has it, so its own folder says which
they are: the master of each is <its folder>/skills/<name>/, such as
plugins/rethread/skills/<name>/. A project declares the skills it uses beyond
those as `<name>: <home>` (skills/README.md). A `repo`
skill's master is skills/<name>/, and a `content` skill's is
projects/<project>/content/skills/<name>/. Any other home is maintained outside
the rethread folder, so it has no master here and is not checked.

Installed copies are found under the desktop app's local skill cache and Claude
Code's synced plugins, or under the colon-separated directories in
BRAIN_SKILL_COPIES: any `skills/<name>/` folder holding a SKILL.md. Copies of a
skill a plugin carries are only those inside an installed copy of that plugin,
since another plugin may have a skill called the same. A copy inside a folder
that the manifest.json beside it lists under `staleDirs` is skipped: Claude Code
keeps the copy a plugin update replaced there until it cleans it up, and nothing
loads it. Each line says how many it skipped. One line per skill says
`in sync`, `DRIFT` (with the copy and the files that differ), `not installed`,
`NO MASTER`, or `TWO MASTERS` when it is said to be maintained in two places. It
never copies anything: bringing a change back to the master is the maintainer's
call.

Exits 1 on drift, a missing master, or two masters, so a script can stop on it.
"""
import json
import os
import pathlib
import re
import sys

# rethread's one frontmatter reader is the plugin's, which sessions run (#121).
# Writing no bytecode leaves that folder exactly what the plugin ships.
sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "plugins/rethread/scripts"))
import frontmatter  # noqa: E402

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import listing  # noqa: E402

DEFAULT_COPIES = "~/Library/Application Support/Claude/local-agent-mode-sessions:~/.claude/plugins/synced"
ITEM = re.compile(r"^([a-z0-9][a-z0-9-]*): (\S.*)$")


def parse_item(item):
    """(name, home) for a declaration's `<name>: <home>` skill item, else None."""
    m = ITEM.match(item)
    return m.groups() if m else None


def master_dir(root, project, name, home):
    """Where a rethread-owned skill's master lives, or None if the rethread folder doesn't own it.

    <root> is the repository and <project> the declaring project's folder."""
    if home == "repo":
        return root / "skills" / name
    if home == "plugin":  # whichever listed plugin carries it, else where Rethread's would
        here = [m for n, _, m in carried(root) if n == name]
        return here[0] if here else root / dict(listing.plugins(root)).get(listing.RETHREAD, "plugins/rethread") / "skills" / name
    if home == "content":
        return project / "content" / "skills" / name
    return None


def carried(root):
    """[(skill name, plugin name, master dir)] for every skill a listed plugin carries."""
    return [(d.name, plugin, d) for plugin, folder in listing.plugins(root)
            for d in sorted((root / folder / "skills").glob("*")) if d.is_dir()]


def masters(root, brain):
    """{skill name: {(home, master dir)}} for every rethread-owned skill.

    <root> holds the plugin and the `repo` masters, <brain> the declaring projects.

    More than one master means a declaration disagrees with another, or with the
    plugin, which main reports."""
    found = {}
    for name, _, master in carried(root):
        found.setdefault(name, set()).add(("plugin", master))
    for f in sorted(brain.glob("projects/*/INSTRUCTIONS.md")):
        try:
            fields, _ = frontmatter.split(f.read_text(encoding="utf-8"))
        except frontmatter.FrontmatterError:
            continue  # tests/projects.sh reports a declaration that won't parse
        skills = (fields or {}).get("skills")
        for item in skills if isinstance(skills, list) else []:
            parsed = parse_item(item)
            master = parsed and master_dir(root, f.parent, *parsed)
            if master:
                found.setdefault(parsed[0], set()).add((parsed[1], master))
    return found


def installed(roots):
    """{skill name: [installed copy folders]}: every skills/<name>/SKILL.md under the roots."""
    found = {}
    for r in roots:
        for p in r.rglob("SKILL.md"):
            if p.parent.parent.name == "skills":
                found.setdefault(p.parent.name, set()).add(p.parent)
    return {name: sorted(dirs) for name, dirs in found.items()}


def in_plugin(copy, plugin):
    """Whether an installed skill folder is inside an installed copy of the plugin of that name."""
    try:
        manifest = json.loads((copy.parent.parent / ".claude-plugin" / "plugin.json").read_text(encoding="utf-8"))
        return manifest["name"] == plugin
    except (OSError, ValueError, KeyError, TypeError):
        return False


def stale(copy, roots):
    """Whether an installed copy sits in a folder Claude Code has marked stale.

    Claude Code names a folder it replaced, by its bare name, under `staleDirs` in
    the manifest.json beside it. Any folder between the copy and the outermost root
    searched counts, so a root named inside another doesn't cut the walk short; a
    manifest that can't be read marks nothing."""
    for folder in [copy, *copy.parents]:
        if not any(r in folder.parents for r in roots):
            return False
        try:
            listed = json.loads((folder.parent / "manifest.json").read_text(encoding="utf-8")).get("staleDirs")
        except (OSError, ValueError, AttributeError):
            continue
        if isinstance(listed, list) and folder.name in listed:
            return True
    return False


def counts(*parts):
    """The parenthesised tail of a report line, from whichever parts it has."""
    parts = [p for p in parts if p]
    return f"  ({'; '.join(parts)})" if parts else ""


def differences(master, copy):
    """What differs between two skill folders, one phrase per file.

    Reads every byte: matching size and timestamp prove nothing about the words."""
    def files(d):
        return {p.relative_to(d) for p in d.rglob("*") if p.is_file() and p.name != ".DS_Store"}

    m, c = files(master), files(copy)
    out = [f"{r} differs" for r in sorted(m & c) if (master / r).read_bytes() != (copy / r).read_bytes()]
    out += [f"{r} only in the master" for r in sorted(m - c)]
    out += [f"{r} only in the copy" for r in sorted(c - m)]
    return out


def main(argv):
    root = pathlib.Path(argv[1] if len(argv) > 1 else pathlib.Path(__file__).resolve().parent.parent)
    brain = pathlib.Path(argv[2]) if len(argv) > 2 else root
    spec = os.environ.get("BRAIN_SKILL_COPIES", DEFAULT_COPIES)
    roots = [r for p in spec.split(":") if p and (r := pathlib.Path(p).expanduser()).is_dir()]
    copies = installed(roots)
    owner = {master: plugin for _, plugin, master in carried(root)}
    bad = False
    for name, homes in sorted(masters(root, brain).items()):
        if len(homes) > 1:
            print(f"TWO MASTERS    {name}  maintained at {', '.join(str(m) for _, m in sorted(homes))}")
            bad = True
            continue
        ((home, master),) = homes
        if not (master / "SKILL.md").is_file():
            print(f"NO MASTER      {name}  {master} has no SKILL.md")
            bad = True
            continue
        here = master.resolve()
        found = [c for c in copies.get(name, []) if c.resolve() != here]
        if home == "plugin":
            found = [c for c in found if in_plugin(c, owner.get(master, listing.RETHREAD))]
        loadable = [c for c in found if not stale(c, roots)]
        skipped = len(found) - len(loadable)
        found = loadable
        note = skipped and f"{skipped} stale {'copy' if skipped == 1 else 'copies'} skipped"
        if not found:
            print(f"not installed  {name}{counts(note)}")
            continue
        drifted = [(c, d) for c in found if (d := differences(master, c))]
        if not drifted:
            print(f"in sync        {name}{counts(f'{len(found)} installed', note)}")
            continue
        bad = True
        print(f"DRIFT          {name}{counts(f'{len(drifted)} of {len(found)} installed copies', note)}")
        for c, d in drifted:
            print(f"  {c}: {'; '.join(d)}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
