#!/usr/bin/env python3
"""Build the page that says how rethread works (#37), docs/how-rethread-works.html.

    python3 bin/how-it-works.py           write the page
    python3 bin/how-it-works.py --check   fail if the page isn't what a build writes

The page is never edited by hand. What it says is docs/how-rethread-works.md; how
it looks is docs/how-rethread-works.template.html; every definition on it is
GLOSSARY.md's, and every skill and its triggers are its SKILL.md's. Change one of
those and build again: tests/how-it-works.sh fails while the page differs.

The markdown is the stdlib subset bin/mdlite.py renders, plus:

    [[Term]] or [[Term|text]]   a glossary term, its definition shown on hover
    [[skill:name]]              a skill, linked to its card
    <!-- @terms: A, B -->       cards for those glossary entries
    <!-- @lifecycle -->         the table after it, one lane per kind
    <!-- @steps -->             the numbered list after it, as steps
    <!-- @cards -->             the list after it, as cards
    <!-- @skills -->            every skill the repository holds, by who carries it
    <!-- @glossary -->          every glossary entry

A term, a skill or a directive the masters don't have fails the build, and so
does a definition written in the page: the glossary is where a term is defined.
Stdlib only, no network.
"""
import html
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# rethread's one frontmatter reader is the plugin's, which sessions run (#121).
# Writing no bytecode leaves that folder exactly what the plugin ships.
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "bin"))
import listing  # noqa: E402
import mdlite  # noqa: E402

sys.path.insert(0, str(ROOT / listing.RETHREAD_FOLDER / "scripts"))
import frontmatter  # noqa: E402

SRC = "docs/how-rethread-works.md"
TEMPLATE = "docs/how-rethread-works.template.html"
PAGE = "docs/how-rethread-works.html"
LIFECYCLE = ["Kind", "Who says yes", "Dated", "Waits in", "Processed by", "Ends up", "Replaced by"]
FLOW = ["Waits in", "Processed by", "Ends up"]
FACTS = ["Who says yes", "Dated", "Replaced by"]
# Who carries a skill, by where its master is (skills/README.md). The plugins are
# the ones the marketplace lists (bin/listing.py), Rethread's first.
RETHREAD_SAYS = ("Carried by every session on the account, in Cowork and Claude Code. "
                 "Each acts only in a session of the rethread folder, or where the owner names it.")
ADD_ON_SAYS = "An add-on: a plugin of its own beside rethread, installed only by an owner who wants it."
OTHER_HOMES = [
    (".claude/skills", "The maintainer", "Loaded by Claude Code sessions in rethread's repository."),
    ("skills", "Kept in the repository for a project", "A skill a project declares with the home repo."),
]


class BuildError(Exception):
    pass


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def glossary():
    """{term: [definition, avoid]} from GLOSSARY.md, in its order."""
    terms, last = {}, None
    for line in (ROOT / "GLOSSARY.md").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^\*\*([^*]+)\*\*: (.*)$", line)
        if m:
            last = m.group(1)
            terms[last] = [m.group(2), ""]
        elif last and line.startswith("_Avoid_: "):
            terms[last][1] = line[len("_Avoid_: "):]
    return terms


def skills():
    """[(home, blurb, [(name, description, path)])], each home that holds any."""
    homes = [(f"{folder}/skills", "The rethread plugin" if name == listing.RETHREAD else f"The {name} add-on",
              RETHREAD_SAYS if name == listing.RETHREAD else ADD_ON_SAYS)
             for name, folder in listing.plugins(ROOT)] + OTHER_HOMES
    out = []
    for where, home, blurb in homes:
        found = []
        for path in sorted(ROOT.glob(where + "/*/SKILL.md")):
            rel = path.relative_to(ROOT).as_posix()
            try:
                fields, _ = frontmatter.split(path.read_text(encoding="utf-8"))
            except frontmatter.FrontmatterError as e:
                raise BuildError(f"{rel}: {e}")
            if not (fields or {}).get("name") or not fields.get("description"):
                raise BuildError(f"{rel} has no name or no description in its frontmatter")
            found.append((fields["name"], fields["description"], rel))
        if found:
            out.append((home, blurb, found))
    return out


def plain(md):
    """Markdown inline text as plain text, for a tooltip."""
    return re.sub(r"[*_`]", "", re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", md))


class Page:
    def __init__(self):
        self.terms = glossary()
        self.by_lower = {t.lower(): t for t in self.terms}
        self.skills = skills()
        self.skill_names = {name for _, _, found in self.skills for name, _, _ in found}
        self.stash = []
        self.line = 0

    def fail(self, why):
        raise BuildError(f"{SRC}:{self.line}: {why}")

    def term(self, name):
        found = self.by_lower.get(name.strip().lower())
        if not found:
            self.fail(f"{name.strip()!r} is not a term GLOSSARY.md defines; "
                      "a word the page needs that the glossary lacks is a ticket of its own")
        return found

    # --- inline --------------------------------------------------------------------
    def keep(self, markup):
        self.stash.append(markup)
        return "\x01%d\x01" % (len(self.stash) - 1)

    def links(self, text):
        def one(m):
            inner = m.group(1)
            if inner.startswith("skill:"):
                name = inner[len("skill:"):].strip()
                if name not in self.skill_names:
                    self.fail(f"{name!r} is not a skill the repository holds")
                return self.keep(f'<a class="skill-ref" href="#skill-{name}"><code>{html.escape(name)}</code></a>')
            name, _, shown = inner.partition("|")
            term = self.term(name)
            tip = html.escape(plain(self.terms[term][0]), quote=True)
            return self.keep(f'<a class="term" href="#term-{slug(term)}" data-def="{tip}">'
                             f'{html.escape(shown or name.strip())}</a>')
        return re.sub(r"\[\[([^\]]+)\]\]", one, text)

    def restore(self, out):
        return re.sub(r"\x01(\d+)\x01", lambda m: self.stash[int(m.group(1))], out)

    def md(self, text):
        return self.restore(mdlite.convert(self.links(text)))

    def inline(self, text):
        return self.restore(mdlite._inline(self.links(text)))

    # --- directives ----------------------------------------------------------------
    def d_terms(self, args, _block):
        cards = []
        for name in [a for a in (s.strip() for s in args.split(",")) if a]:
            term = self.term(name)
            cards.append(f'<div class="role"><h3><a href="#term-{slug(term)}">{html.escape(term)}</a></h3>'
                         f'<p>{mdlite._inline(self.terms[term][0])}</p></div>')
        return f'<div class="roles">{"".join(cards)}</div>'

    def d_lifecycle(self, _args, block):
        rows = [mdlite._cells(r) for r in block if r.strip()]
        if len(rows) < 3 or not re.match(r"^[\s:|-]+$", "|".join(rows[1])):
            self.fail("@lifecycle takes the table right after it")
        if rows[0] != LIFECYCLE:
            self.fail(f"@lifecycle's table has the columns {' | '.join(LIFECYCLE)}")
        lanes = []
        for n, row in enumerate(rows[2:]):
            cells = dict(zip(LIFECYCLE, row))
            m = re.fullmatch(r"\[\[([^\]|]+)\]\]", cells["Kind"].strip())
            if not m:
                self.fail("a @lifecycle row's Kind is one glossary term, as [[Term]]")
            term = self.term(m.group(1))
            stations = "".join(
                f'<li class="station"><span class="label">{col}</span>{self.inline(cells[col])}</li>'
                for col in FLOW)
            facts = "".join(f"<dt>{col}</dt><dd>{self.inline(cells[col])}</dd>" for col in FACTS)
            lanes.append(
                f'<article class="lane" id="lane-{slug(term)}" style="--hue:var(--k{n % 4})">'
                f'<header><h3>{self.inline(cells["Kind"])}</h3>'
                f'<p>{mdlite._inline(self.terms[term][0])}</p></header>'
                f'<ol class="flow">{stations}</ol><dl class="facts">{facts}</dl></article>')
        return f'<div class="lanes">{"".join(lanes)}</div>'

    def listed(self, name, block):
        """@steps and @cards: the list after it, its class the directive's name."""
        out = self.md("\n".join(block))
        if not re.match(r"^<[ou]l>", out):
            self.fail(f"@{name} takes the list right after it")
        return re.sub(r"^<([ou]l)>", rf'<\1 class="{name}">', out, count=1)

    def d_steps(self, _args, block):
        return self.listed("steps", block)

    def d_cards(self, _args, block):
        return self.listed("cards", block)

    def d_skills(self, _args, _block):
        groups = []
        for home, blurb, found in self.skills:
            cards = "".join(
                f'<article class="skill" id="skill-{name}"><h4><code>{html.escape(name)}</code></h4>'
                f'<p>{html.escape(desc, quote=False)}</p><p class="path"><code>{html.escape(path)}</code></p></article>'
                for name, desc, path in found)
            groups.append(f'<div class="home"><h3>{html.escape(home)}</h3><p class="blurb">{blurb}</p>'
                          f'<div class="skillgrid">{cards}</div></div>')
        return "".join(groups)

    def d_glossary(self, _args, _block):
        items = "".join(
            f'<div class="entry" id="term-{slug(t)}"><dt>{html.escape(t)}</dt><dd>{mdlite._inline(d)}'
            + (f'<p class="avoid"><span>Avoid</span> {mdlite._inline(a)}</p>' if a else "") + "</dd></div>"
            for t, (d, a) in self.terms.items())
        return f'<dl class="glossary">{items}</dl>'

    BLOCK = {"lifecycle", "steps", "cards"}

    # --- the page ------------------------------------------------------------------
    def body(self, lines, first):
        """lines of one section, numbered from first, as HTML."""
        out, buf, i = [], [], 0

        def flush():
            if buf:
                out.append(self.md("\n".join(buf)))
                buf.clear()
        while i < len(lines):
            self.line = first + i
            ln = lines[i]
            if re.match(r"^\*\*[^*]+\*\*:", ln):
                self.fail(f"{ln.split('**')[1]!r} is defined here; a term is defined only in GLOSSARY.md, "
                          "and the page shows it with [[Term]] or <!-- @terms: Term -->")
            m = re.match(r"^<!--\s*@(\w+)(?::\s*(.*?))?\s*-->\s*$", ln)
            if not m:
                buf.append(ln)
                i += 1
                continue
            flush()
            name, args = m.group(1), m.group(2) or ""
            handler = getattr(self, f"d_{name}", None)
            if handler is None:
                self.fail(f"@{name} is not a directive this build knows")
            i += 1
            block = []
            if name in self.BLOCK:
                while i < len(lines) and not lines[i].strip():
                    i += 1
                while i < len(lines) and lines[i].strip():
                    block.append(lines[i])
                    i += 1
            out.append(handler(args, block))
        flush()
        return "\n".join(out)

    def build(self):
        text = (ROOT / SRC).read_text(encoding="utf-8")
        lines = text.split("\n")
        title_at = next((n for n, l in enumerate(lines) if l.startswith("# ")), None)
        if title_at is None:
            raise BuildError(f"{SRC} has no # title")
        title = lines[title_at][2:].strip()
        heads = [n for n, l in enumerate(lines) if l.startswith("## ")] + [len(lines)]
        lead = self.body(lines[title_at + 1:heads[0]], title_at + 2)
        sections, nav = [], []
        for a, b in zip(heads, heads[1:]):
            head = self.inline(lines[a][3:].strip())
            sid = slug(re.sub(r"<[^>]+>", "", head))
            nav.append(f'<a href="#{sid}">{head}</a>')
            sections.append(f'<section id="{sid}"><h2>{head}</h2>'
                            f'{self.body(lines[a + 1:b], a + 2)}</section>')
        fill = {"title": html.escape(title), "lead": lead, "nav": "\n".join(nav), "body": "\n".join(sections)}
        # In one pass, so a placeholder's text inside what fills another is left as it is.
        return re.sub(r"\{\{(\w+)\}\}", lambda m: fill.get(m.group(1), m.group(0)),
                      (ROOT / TEMPLATE).read_text(encoding="utf-8"))


def main(argv):
    if argv not in ([], ["--check"]):
        sys.exit(__doc__)
    try:
        page = Page().build()
    except BuildError as e:
        sys.exit(f"how-it-works: {e}")
    target = ROOT / PAGE
    if argv == ["--check"]:
        if not target.is_file() or target.read_text(encoding="utf-8") != page:
            sys.exit(f"how-it-works: {PAGE} isn't what its markdown, template, GLOSSARY.md and the "
                     f"skills build: run python3 bin/how-it-works.py, and edit {SRC} or {TEMPLATE}, "
                     "never the page")
        return 0
    target.write_text(page, encoding="utf-8")
    print(f"wrote {PAGE}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
