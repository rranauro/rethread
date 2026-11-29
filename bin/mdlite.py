"""Minimal Markdown -> HTML renderer. No dependencies, stdlib only.

Covers exactly the subset this rethread folder uses: ATX headings, paragraphs, fenced code,
blockquotes, bullet and ordered lists (one level of nesting), pipe tables with
alignment, horizontal rules, and inline code/bold/italic/strike/links.

Deliberately not a general Markdown implementation — it is a renderer for known
input. If an entry ever needs something outside this subset, extend it here.
"""
import re, html

_TOKEN = "\x00CODE%d\x00"


def _inline(s, esc=True):
    # 1. pull code spans out first so nothing formats inside them
    spans = []
    def stash(m):
        spans.append(m.group(1))
        return _TOKEN % (len(spans) - 1)
    s = re.sub(r"`([^`]+)`", stash, s)

    if esc:
        s = html.escape(s, quote=False)

    # 2. links before emphasis (link text may contain emphasis, URLs may contain _)
    s = re.sub(r"\[([^\]]*)\]\(([^)\s]+)\)",
               lambda m: f'<a href="{html.escape(m.group(2), quote=True)}">{m.group(1)}</a>', s)
    # bare URLs
    s = re.sub(r"(?<![\"(>])\b(https?://[^\s<)]+)", r'<a href="\1">\1</a>', s)

    s = re.sub(r"\*\*\*(.+?)\*\*\*", r"<strong><em>\1</em></strong>", s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"~~(.+?)~~", r"<del>\1</del>", s)
    s = re.sub(r"(?<![\w*])\*([^*\n]+)\*(?![\w*])", r"<em>\1</em>", s)
    s = re.sub(r"(?<![\w_])_([^_\n]+)_(?![\w_])", r"<em>\1</em>", s)

    # 3. restore code spans
    for i, c in enumerate(spans):
        s = s.replace(_TOKEN % i, f"<code>{html.escape(c, quote=False)}</code>")
    return s


def _cells(row):
    row = row.strip()
    if row.startswith("|"): row = row[1:]
    if row.endswith("|"): row = row[:-1]
    out, cur, esc = [], "", False
    for ch in row:                      # respect \| escapes
        if esc: cur += ch; esc = False; continue
        if ch == "\\": esc = True; continue
        if ch == "|": out.append(cur); cur = ""; continue
        cur += ch
    out.append(cur)
    return [c.strip() for c in out]


def convert(text):
    lines = text.replace("\r\n", "\n").split("\n")
    out, i, n = [], 0, len(lines)

    def close_p(buf):
        if buf:
            out.append("<p>" + _inline(" ".join(buf)) + "</p>")
            buf.clear()

    para = []
    while i < n:
        ln = lines[i]

        # fenced code
        m = re.match(r"^\s*```+\s*([\w+-]*)\s*$", ln)
        if m:
            close_p(para)
            lang, body, i = m.group(1), [], i + 1
            while i < n and not re.match(r"^\s*```+\s*$", lines[i]):
                body.append(lines[i]); i += 1
            i += 1
            cls = f' class="language-{lang}"' if lang else ""
            out.append(f"<pre><code{cls}>" + html.escape("\n".join(body), quote=False) + "</code></pre>")
            continue

        # html comment block — drop it
        if ln.strip().startswith("<!--"):
            close_p(para)
            while i < n and "-->" not in lines[i]: i += 1
            i += 1
            continue

        if not ln.strip():
            close_p(para); i += 1; continue

        # horizontal rule
        if re.match(r"^\s*([-*_])(\s*\1){2,}\s*$", ln):
            close_p(para); out.append("<hr>"); i += 1; continue

        # heading
        m = re.match(r"^(#{1,6})\s+(.*?)\s*#*\s*$", ln)
        if m:
            close_p(para)
            lv = len(m.group(1))
            txt = _inline(m.group(2))
            slug = re.sub(r"[^a-z0-9]+", "-", re.sub(r"<[^>]+>", "", m.group(2)).lower()).strip("-")
            out.append(f'<h{lv} id="{slug}">{txt}</h{lv}>')
            i += 1; continue

        # table: header row followed by a delimiter row
        if ln.lstrip().startswith("|") and i + 1 < n and re.match(r"^\s*\|[\s:|-]+\|\s*$", lines[i + 1]):
            close_p(para)
            head = _cells(ln)
            aligns = []
            for c in _cells(lines[i + 1]):
                l, r = c.startswith(":"), c.endswith(":")
                aligns.append("center" if l and r else "right" if r else "left")
            i += 2
            rows = []
            while i < n and lines[i].lstrip().startswith("|"):
                rows.append(_cells(lines[i])); i += 1
            def td(tag, cells):
                res = ""
                for k, c in enumerate(cells):
                    a = aligns[k] if k < len(aligns) else "left"
                    sty = f' style="text-align:{a}"' if a != "left" else ""
                    res += f"<{tag}{sty}>{_inline(c)}</{tag}>"
                return "<tr>" + res + "</tr>"
            out.append("<table>" + td("th", head) + "".join(td("td", r) for r in rows) + "</table>")
            continue

        # blockquote (consume contiguous > lines, render recursively)
        if ln.lstrip().startswith(">"):
            close_p(para)
            buf = []
            while i < n and lines[i].lstrip().startswith(">"):
                buf.append(re.sub(r"^\s*>\s?", "", lines[i])); i += 1
            out.append("<blockquote>" + convert("\n".join(buf)) + "</blockquote>")
            continue

        # lists
        m = re.match(r"^(\s*)([-*+]|\d+[.)])\s+(.*)$", ln)
        if m:
            close_p(para)
            ordered = not m.group(2) in ("-", "*", "+")
            tag = "ol" if ordered else "ul"
            items, base = [], len(m.group(1))
            while i < n:
                mm = re.match(r"^(\s*)([-*+]|\d+[.)])\s+(.*)$", lines[i])
                if mm and len(mm.group(1)) >= base:
                    if len(mm.group(1)) > base:            # nested block
                        sub = []
                        while i < n:
                            m2 = re.match(r"^(\s*)([-*+]|\d+[.)])\s+", lines[i])
                            if m2 and len(m2.group(1)) > base:
                                sub.append(lines[i][base + 2:]); i += 1
                            else: break
                        if items: items[-1] += convert("\n".join(sub))
                        continue
                    items.append(_inline(mm.group(3))); i += 1
                elif lines[i].strip() and not lines[i].lstrip().startswith(("#", ">", "|", "```")) \
                        and len(lines[i]) - len(lines[i].lstrip()) > base:
                    if items: items[-1] += " " + _inline(lines[i].strip())   # continuation
                    i += 1
                else: break
            out.append(f"<{tag}>" + "".join(f"<li>{x}</li>" for x in items) + f"</{tag}>")
            continue

        para.append(ln.strip()); i += 1

    close_p(para)
    return "\n".join(out)
