#!/usr/bin/env python3
"""Render a rethread folder to a browsable static site in its site/.

    python3 bin/publish.py <brain-folder>

bin/brain publish passes the rethread folder bin/brain where names (#140). The
repository holds no content, so there is nothing to render without one.

Markdown stays canonical. This is a read-only view: nothing here is a source of
truth, and site/ can be deleted and regenerated at any time.
No network, no API calls, no agent — deterministic and free.
"""
import re, json, html, pathlib, shutil, datetime, sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
# rethread's one frontmatter reader is the plugin's, which sessions run (#121).
# Writing no bytecode leaves that folder exactly what the plugin ships.
sys.dont_write_bytecode = True
sys.path.insert(1, str(HERE.parent / "plugins/rethread/scripts"))
import mdlite   # local, stdlib-only renderer — no install step
import frontmatter

if len(sys.argv) != 2:
    sys.exit("usage: python3 bin/publish.py <brain-folder> (bin/brain publish passes the one bin/brain where names)")
ROOT = pathlib.Path(sys.argv[1]).resolve()
SITE = ROOT / "site"


CSS = """
:root{--bg:#fbfaf7;--fg:#1a1a19;--dim:#6b6b66;--rule:#e3e0d8;--card:#fff;--accent:#2f6b4f;--code:#f1efe9;--warn:#a9502f}
@media(prefers-color-scheme:dark){:root{--bg:#14151a;--fg:#e8e8e4;--dim:#8f8f88;--rule:#2a2b31;--card:#1b1c22;--accent:#7cc099;--code:#1f2027;--warn:#de9068}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.6 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif}
.wrap{max-width:860px;margin:0 auto;padding:0 20px 80px}
header{position:sticky;top:0;background:var(--bg);border-bottom:1px solid var(--rule);padding:12px 0;margin-bottom:28px;z-index:5}
header .wrap{padding-bottom:0}
nav a{color:var(--dim);text-decoration:none;margin-right:16px;font-size:14px}
nav a:hover,nav a.on{color:var(--accent)}
h1{font-size:30px;line-height:1.25;margin:24px 0 6px}
h2{font-size:21px;margin:32px 0 8px;padding-bottom:5px;border-bottom:1px solid var(--rule)}
h3{font-size:17px;margin:24px 0 6px}
a{color:var(--accent)}
code{background:var(--code);padding:1px 5px;border-radius:3px;font-size:13.5px}
pre{background:var(--code);padding:12px 14px;border-radius:6px;overflow-x:auto}
pre code{background:none;padding:0}
table{border-collapse:collapse;width:100%;margin:14px 0;font-size:14.5px;display:block;overflow-x:auto}
th,td{border:1px solid var(--rule);padding:7px 10px;text-align:left;vertical-align:top}
th{background:var(--code)}
blockquote{margin:14px 0;padding:10px 14px;border-left:3px solid var(--warn);background:var(--code);border-radius:0 5px 5px 0}
blockquote p{margin:4px 0}
.meta{color:var(--dim);font-size:13px;margin-bottom:22px}
.card{display:block;background:var(--card);border:1px solid var(--rule);border-radius:7px;padding:13px 15px;margin:9px 0;text-decoration:none;color:inherit}
.card:hover{border-color:var(--accent)}
.card b{display:block;font-size:16px;margin-bottom:3px}
.card span{color:var(--dim);font-size:13.5px}
.pill{display:inline-block;font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--dim);border:1px solid var(--rule);border-radius:99px;padding:1px 8px;margin-left:7px}
#q{width:100%;padding:10px 13px;font-size:15px;border:1px solid var(--rule);border-radius:7px;background:var(--card);color:var(--fg);margin:6px 0 18px}
.hit em{background:rgba(124,192,153,.25);font-style:normal}
.none{color:var(--dim);font-style:italic}
"""

def nav(depth, here=""):
    up = "../" * depth
    items = [("index.html","Home"),("projects.html","Projects"),("wiki.html","Wiki"),("archive.html","Archive")]
    return "".join(f'<a href="{up}{h}" class="{"on" if h==here else ""}">{n}</a>' for h,n in items)

def page(title, body, depth, here="", meta=""):
    return f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title><style>{CSS}</style></head><body>
<header><div class="wrap"><nav>{nav(depth,here)}</nav></div></header>
<div class="wrap">{f'<div class="meta">{meta}</div>' if meta else ''}{body}</div></body></html>"""

def render(md_text, src_rel, rendered):
    """rendered = set of repo-relative .md paths that become pages.

    A link is rewritten to .html only if its target is actually one of those.
    Anything else (CLAUDE.md, prompts/, archive/) stays a .md link pointing at
    the real file on disk, which the browser will still open."""
    out = mdlite.convert(md_text)
    base = (ROOT / src_rel).parent

    def fix(m):
        href, frag = m.group(1), m.group(2) or ""
        try:
            target = (base / (href + ".md")).resolve().relative_to(ROOT)
        except (ValueError, OSError):
            return m.group(0)
        return f'href="{href}.html{frag}"' if target in rendered else m.group(0)

    return re.sub(r'href="((?!https?:|/)[^"]*?)\.md(#[^"]*)?"', fix, out)

def first_para(md_text):
    for block in md_text.split("\n\n"):
        b = block.strip()
        if b and not b.startswith(("#", ">", "|", "-", "*", "**Repo", "**Status", "**Cadence", "**Lives", "**Also")):
            return re.sub(r"[`*\[\]]", "", b).replace("\n", " ")[:190]
    return ""

def card_line(md_text):
    """An entry's frontmatter summary, or its first paragraph if it has none."""
    try:
        fm, body = frontmatter.split(md_text)
    except frontmatter.FrontmatterError:
        fm, body = None, md_text
    return (fm or {}).get("summary") or first_para(body)

ENTRY_NAME = re.compile(r"^[a-z0-9-]+\.md$")


def wiki_entries():
    """Topic entries in wiki/, sorted. Entries have kebab-case names; an uppercase
    file such as INDEX.md is about the entries, not one of them."""
    return sorted(f for f in (ROOT / "wiki").glob("*.md") if ENTRY_NAME.match(f.name))


def title_of(md_text, fallback):
    m = re.search(r"^#\s+(.+)$", md_text, re.M)
    return re.sub(r"[`*]", "", m.group(1)).strip() if m else fallback

def main():
    # Rebuild cleanly where possible. Some sandboxed/managed filesystems refuse
    # unlink; in that case fall back to overwriting in place and say so, rather
    # than failing the build.
    stale = False
    if SITE.exists():
        try:
            shutil.rmtree(SITE)
        except (PermissionError, OSError):
            stale = True
    SITE.mkdir(exist_ok=True)
    def entries(sub):  # a content folder's entries, sorted; none where it is missing
        return sorted((ROOT / sub).iterdir()) if (ROOT / sub).is_dir() else []
    index = []   # search index

    # every .md that becomes a page — computed up front so link rewriting knows
    rendered = set()
    for d in entries("projects"):
        if d.is_dir() and not d.name.startswith("_"):
            # A project's content/ pages render only when it has a README, as below.
            if (d / "content" / "README.md").exists():
                for n in (d / "content").glob("*.md"):
                    rendered.add(pathlib.Path("projects") / d.name / "content" / n.name)
    for f in wiki_entries():
        rendered.add(pathlib.Path("wiki") / f.name)

    def emit(src: pathlib.Path, rel: pathlib.Path, kind: str):
        raw = src.read_text(errors="replace")
        # The frontmatter isn't shown on the page, but its summary becomes the card
        # line and its questions stay in the search text: they're what a search for
        # a synonym the entry never uses will hit.
        try:
            fm, text = frontmatter.split(raw)
        except frontmatter.FrontmatterError:
            fm, text = None, raw
        t = title_of(text, src.stem)
        depth = len(rel.parts) - 1
        dest = SITE / rel.with_suffix(".html")
        dest.parent.mkdir(parents=True, exist_ok=True)
        flags = len(re.findall(r"\*\*Unresolved:\*\*", text))
        meta = f"{kind} · {src.relative_to(ROOT)}"
        if flags: meta += f" · {flags} unresolved"
        dest.write_text(page(t, render(text, rel, rendered), depth, meta=meta))
        index.append({"t": t, "u": str(rel.with_suffix(".html")), "k": kind,
                      "s": card_line(raw),
                      "b": re.sub(r"\s+", " ", re.sub(r"[*`>|#\[\]]", "", raw))[:3000].lower()})
        return t, flags

    # ---- projects ----
    prows = []
    for d in entries("projects"):
        if not d.is_dir() or d.name.startswith("_"): continue
        rd = d / "content" / "README.md"
        if not rd.exists(): continue
        t, flags = emit(rd, pathlib.Path("projects") / d.name / "content" / "README.md", "project")
        status = (re.search(r"\*\*Status:\*\*\s*(.+)", rd.read_text()) or [None, ""])[1].strip()
        notes = sorted(n for n in (d / "content").glob("*.md") if n.name != "README.md")
        for n in notes:
            emit(n, pathlib.Path("projects") / d.name / "content" / n.name, "note")
        prows.append((t, f"projects/{d.name}/content/README.html", status, first_para(rd.read_text()), len(notes), flags))

    # ---- wiki ----
    wrows = []
    for f in wiki_entries():
        t, flags = emit(f, pathlib.Path("wiki") / f.name, "wiki")
        wrows.append((t, f"wiki/{f.name[:-3]}.html", card_line(f.read_text()), flags))

    def cards(rows):
        if not rows: return '<p class="none">nothing yet</p>'
        out = []
        for r in rows:
            t, u, sub = r[0], r[1], r[2]
            extra = ""
            if len(r) > 3 and isinstance(r[-1], int) and r[-1]:
                extra = f'<span class="pill">{r[-1]} unresolved</span>'
            out.append(f'<a class="card" href="{u}"><b>{html.escape(t)}{extra}</b><span>{html.escape(sub or "")}</span></a>')
        return "".join(out)

    # ---- listing pages ----
    (SITE/"projects.html").write_text(page("Projects",
        "<h1>Projects</h1>" + cards([(t,u,(st+" — " if st else "")+s, f) for t,u,st,s,n,f in prows]), 0, "projects.html"))
    (SITE/"wiki.html").write_text(page("Wiki",
        "<h1>Wiki</h1>" + cards(wrows), 0, "wiki.html"))

    arch = entries("archive")
    arows = "".join(
        f'<tr><td><a href="../archive/{html.escape(a.name)}">{html.escape(a.name)}</a></td>'
        f'<td>{a.stat().st_size//1024} KB</td></tr>'
        for a in arch if a.name != "INDEX.tsv")
    (SITE/"archive.html").write_text(page("Archive",
        "<h1>Archive</h1><p class='meta'>Processed sources. Links open the original file on disk.</p>"
        f"<table><tr><th>File</th><th>Size</th></tr>{arows}</table>", 0, "archive.html"))

    # ---- home ----
    total_flags = sum(r[5] for r in prows) + sum(r[3] for r in wrows)
    home = f"""<h1>Second Brain</h1>
<div class="meta">{len(prows)} projects · {len(wrows)} wiki entries · {len([a for a in arch if a.name!='INDEX.tsv'])} archived sources · {total_flags} unresolved · built {datetime.date.today()}</div>
<input id="q" placeholder="Search everything…" autocomplete="off">
<div id="results"></div>
<div id="home">
<h2>Projects</h2>{cards([(t,u,(st+" — " if st else "")+s,f) for t,u,st,s,n,f in prows])}
<h2>Wiki</h2>{cards(wrows)}
</div>
<script>
const IDX={json.dumps(index)};
const q=document.getElementById('q'),R=document.getElementById('results'),H=document.getElementById('home');
q.addEventListener('input',()=>{{
  const v=q.value.trim().toLowerCase();
  if(v.length<2){{R.innerHTML='';H.style.display='';return;}}
  H.style.display='none';
  const hits=IDX.filter(d=>d.t.toLowerCase().includes(v)||d.b.includes(v)).slice(0,40);
  R.innerHTML=hits.length?hits.map(d=>{{
    let ctx='';const i=d.b.indexOf(v);
    if(i>-1){{const s=Math.max(0,i-70);ctx=(s?'…':'')+d.b.slice(s,i+140)+'…';}}
    return `<a class="card hit" href="${{d.u}}"><b>${{d.t}}<span class="pill">${{d.k}}</span></b><span>${{ctx||d.s}}</span></a>`;
  }}).join(''):'<p class="none">no matches</p>';
}});
</script>"""
    (SITE/"index.html").write_text(page("Second Brain", home, 0, "index.html"))
    if stale:
        print("  note: could not clear site/ first — pages overwritten in place;")
        print("        a renamed or deleted entry may leave a stale page behind.")
    print(f"  {len(index)} pages -> {SITE}")
    print(f"  open file://{SITE}/index.html")

main()
