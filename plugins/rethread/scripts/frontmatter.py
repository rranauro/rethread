"""Read the frontmatter block at the top of a wiki entry. Stdlib only.

The block is a fixed, simple subset of YAML, not general YAML:

    ---
    date: 2026-11-04
    summary: One or two plain sentences.
    questions:
      - A question someone would ask to find this entry?
    atoms:
      - decision: What was decided, and why (2026-11-04)
    supersedes:
      - older-entry.md
    ---

Each line is either `key: value` (value is plain text to the end of the line)
or `key:` followed by `  - item` lines. `key: []` is an empty list. Surrounding
double quotes on a value are dropped. Nothing else is understood — no nesting,
no multi-line strings — and anything else is an error, so a malformed block
fails loudly instead of being half-read. WIKI.md defines the keys.
"""
import re

FENCE = "---"


class FrontmatterError(ValueError):
    pass


def split(text):
    """Return (fields, body). fields is None when the text has no frontmatter."""
    if not text.startswith(FENCE + "\n"):
        return None, text
    end = text.find("\n" + FENCE + "\n", len(FENCE))
    if end == -1:
        raise FrontmatterError("frontmatter opened with --- but never closed")
    block = text[len(FENCE) + 1:end]
    body = text[end + len(FENCE) + 2:].lstrip("\n")
    return parse(block), body


def _unquote(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] == '"':
        v = v[1:-1].replace('\\"', '"')
    return v


def parse(block):
    fields, current = {}, None
    for n, line in enumerate(block.split("\n"), 1):
        if not line.strip():
            continue
        item = re.match(r"^\s+-\s+(.*)$", line)
        if item:
            if current is None:
                raise FrontmatterError(f"line {n}: list item with no key above it")
            fields[current].append(_unquote(item.group(1)))
            continue
        kv = re.match(r"^([a-z_]+):(?:\s+(.*))?$", line)
        if not kv:
            raise FrontmatterError(f"line {n}: not 'key: value' or '  - item': {line!r}")
        key, value = kv.group(1), (kv.group(2) or "").strip()
        if key in fields:
            raise FrontmatterError(f"line {n}: duplicate key {key!r}")
        if value == "":
            fields[key], current = [], key
        elif value == "[]":
            fields[key], current = [], None
        else:
            fields[key], current = _unquote(value), None
    return fields


def strip(text):
    """The text without its frontmatter block, for renderers."""
    try:
        return split(text)[1]
    except FrontmatterError:
        return text
