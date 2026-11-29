"""Split a shell command into the simple commands it would run, without running it.

Only as much of the shell as a guard needs: quoting, variables, redirections,
heredocs, command substitution, and which commands share a subshell or a
pipeline. Anything it can't read raises Unreadable.
"""
import bisect

KEYWORDS = {"if", "then", "elif", "else", "while", "until", "do", "!", "{", "time", "fi", "done", "esac", "}"}


class Unreadable(Exception):
    pass


class Word:
    """One word: literal text, and what the shell would put in its place."""

    def __init__(self):
        self.parts = []  # ("text", str) | ("var", name) | ("sub", [Command]) | ("unknown", None)
        self.quoted = False
        self.fd = ""

    def add(self, kind, value):
        if kind == "text" and self.parts and self.parts[-1][0] == "text":
            self.parts[-1] = ("text", self.parts[-1][1] + value)
        else:
            self.parts.append((kind, value))

    @property
    def text(self):
        """Its own text, without what the shell would put in."""
        return "".join(v for k, v in self.parts if k == "text")

    @property
    def literal(self):
        """Its text, where nothing in it waits on the shell; else None."""
        return self.text if all(k == "text" for k, _ in self.parts) else None


class Command:
    """One simple command, or the mark that a subshell opens or closes."""

    def __init__(self, mark=None):
        self.mark = mark        # "open", "close", or None
        self.words = []
        self.redirects = []     # (operator, Word or None); a heredoc's Word is its body
        self.keywords = []      # reserved words before it
        self.after = ""         # the operator that ends it


OPERATORS = ("&&", "||", ";;", "|&", ";", "|", "&")
DIGITS = "0123456789"  # a redirect's descriptor number; bash reads no other digits
REDIRECTS = ("<<<", "<<-", "&>>", "<<", ">>", ">|", "<>", ">&", "<&", "&>", ">", "<")


class _Reader:
    def __init__(self, text):
        self.t = text.replace("\\\n", "")
        # A quoted heredoc keeps the backslash-newlines t has joined, so its body
        # is read from text (#125): where each joined piece starts in t and in text.
        # Each piece: (where it starts in t, where it starts in text, its length).
        self.text, self.pieces, n = text, [], 0
        for piece in text.split("\\\n"):
            self.pieces.append((len(self.pieces) and self.pieces[-1][0] + self.pieces[-1][2], n, len(piece)))
            n += len(piece) + 2
        self.i = 0
        self.heredocs = []  # (Word to fill, delimiter, strip tabs, quoted)

    def read(self, until=None):
        """Every command up to `until` (")" or "`"), or to the end."""
        out, cmd, depth = [], Command(), 0

        def end(op):
            nonlocal cmd
            if cmd.words or cmd.redirects or cmd.keywords:
                cmd.after = op
                out.append(cmd)
            cmd = Command()

        while True:
            if self.i >= len(self.t):
                if until or depth:
                    raise Unreadable("a bracket is never closed")
                end("")
                self.take_heredocs()
                return out
            c = self.t[self.i]
            if c in " \t\r":
                self.i += 1
            elif c == "\n":
                self.i += 1
                end(";")
                self.take_heredocs()
            elif c == "#":
                while self.i < len(self.t) and self.t[self.i] != "\n":
                    self.i += 1
            elif until and c == until and not (until == ")" and depth):
                self.i += 1
                end("")
                return out
            elif c == "(":
                self.i += 1
                if cmd.words:  # name() starts a function, read as the commands in it
                    cmd = Command()
                    while self.i < len(self.t) and self.t[self.i] in " )":
                        self.i += 1
                    continue
                opened = Command("open")
                opened.keywords, cmd = cmd.keywords, Command()
                out.append(opened)
                depth += 1
            elif c == ")":
                self.i += 1
                end("")
                if depth:  # else it ends a case pattern
                    depth -= 1
                    closed = Command("close")
                    closed.after = self.operator() or ""
                    out.append(closed)
            elif self.redirect_here():
                cmd.redirects.append(self.redirect())
            else:
                op = self.operator()
                if op:
                    end(op)
                    continue
                word = self.word()
                text = word.literal
                if not cmd.words and not word.quoted and text in KEYWORDS:
                    cmd.keywords.append(text)
                else:
                    cmd.words.append(word)

    def operator(self):
        while self.i < len(self.t) and self.t[self.i] in " \t":
            self.i += 1
        if self.t.startswith("&>", self.i):
            return None
        for op in OPERATORS:
            if self.t.startswith(op, self.i):
                self.i += len(op)
                return op
        return None

    def redirect_here(self):
        j = self.i
        while j < len(self.t) and self.t[j] in DIGITS:
            j += 1
        if self.t.startswith(("<(", ">("), j):
            return False
        return any(self.t.startswith(r, j) for r in REDIRECTS)

    def redirect(self):
        start = self.i
        while self.t[self.i] in DIGITS:
            self.i += 1
        fd = self.t[start:self.i]
        op = next(r for r in REDIRECTS if self.t.startswith(r, self.i))
        self.i += len(op)
        while self.i < len(self.t) and self.t[self.i] in " \t":
            self.i += 1
        word = self.word()
        if op in ("<<", "<<-"):
            body = Word()
            self.heredocs.append((body, word.text, op == "<<-", word.quoted))
            word = body
        word.fd = fd  # the file descriptor it redirects, where one is named
        return op, word

    def take_heredocs(self):
        pending, self.heredocs = self.heredocs, []
        for body, mark, tabs, quoted in pending:
            if quoted and len(self.pieces) > 1:
                text, end = _body(self.text, self.given(self.i), mark, tabs)
                self.i = self.joined(end)
            else:
                text, self.i = _body(self.t, self.i, mark, tabs)
            body.add("text", text)
            body.quoted = quoted  # the shell writes it as it is
            if not quoted and ("$(" in text or "`" in text):
                _expansions(text, body)

    def given(self, i):
        """Where a place in t is in the text as given: at a join, before the backslash-newline t dropped."""
        k = bisect.bisect_right([p[0] for p in self.pieces], i) - 1
        at, was, size = self.pieces[k]
        if k and i == at:
            return self.pieces[k - 1][1] + self.pieces[k - 1][2]
        return was + i - at

    def joined(self, i):
        """Where a place in the text as given is in t."""
        at, was, size = self.pieces[bisect.bisect_right([p[1] for p in self.pieces], i) - 1]
        return at + min(i - was, size)

    def word(self):
        w = Word()
        while self.i < len(self.t):
            c = self.t[self.i]
            if c in " \t\r\n;|&)" or (c in "<>" and not self.t.startswith(("<(", ">("), self.i)):
                if c == "&" and not w.parts:
                    self.i += 1
                break
            if c == "(":
                if w.parts and w.parts[-1][0] == "text" and w.parts[-1][1].endswith("="):
                    self.i += 1  # an array: its items are read as one value
                    self.read(")")
                    w.add("unknown", None)
                    continue
                break
            if c == "'":
                stop = self.t.find("'", self.i + 1)
                if stop < 0:
                    raise Unreadable("a quote is never closed")
                w.add("text", self.t[self.i + 1:stop])
                w.quoted, self.i = True, stop + 1
            elif c == '"':
                self.i += 1
                w.quoted = True
                w.add("text", "")
                self.double(w)
            elif c == "\\":
                w.add("text", self.t[self.i + 1:self.i + 2])
                w.quoted = True
                self.i += 2
            elif c == "$" or c == "`":
                self.dollar(w)
            elif self.t.startswith(("<(", ">("), self.i):
                self.i += 2
                w.add("sub", self.read(")"))
            else:
                w.add("text", c)
                self.i += 1
        return w

    def double(self, w):
        while self.i < len(self.t):
            c = self.t[self.i]
            if c == '"':
                self.i += 1
                return
            if c == "\\" and self.t[self.i + 1:self.i + 2] in ('"', "\\", "$", "`"):
                w.add("text", self.t[self.i + 1])
                self.i += 2
            elif c in "$`":
                self.dollar(w)
            else:
                w.add("text", c)
                self.i += 1
        raise Unreadable("a quote is never closed")

    def dollar(self, w):
        t = self.t
        if t[self.i] == "`":
            self.i += 1
            w.add("sub", self.read("`"))
        elif t.startswith("$((", self.i):
            stop = t.find("))", self.i)
            if stop < 0:
                raise Unreadable("a sum is never closed")
            self.i = stop + 2
            w.add("unknown", None)
        elif t.startswith("$(", self.i):
            self.i += 2
            w.add("sub", self.read(")"))
        elif t.startswith("$'", self.i):
            stop = t.find("'", self.i + 2)
            if stop < 0:
                raise Unreadable("a quote is never closed")
            w.add("text", t[self.i + 2:stop])
            w.quoted, self.i = True, stop + 1
        elif t.startswith("${", self.i):
            stop = t.find("}", self.i)
            if stop < 0:
                raise Unreadable("a variable is never closed")
            name, self.i = t[self.i + 2:stop], stop + 1
            w.add(*(("var", name) if name.replace("_", "").isalnum() else ("unknown", None)))
        else:
            j = self.i + 1
            while j < len(t) and (t[j].isalnum() or t[j] == "_"):
                j += 1
            if j == self.i + 1 and j < len(t) and t[j] in "?!@*#$-":
                j += 1
            name, self.i = t[self.i + 1:j], j
            w.add(*(("var", name) if name else ("text", "$")))


def _expansions(text, body):
    """The commands an unquoted heredoc runs to fill itself in."""
    r = _Reader(text)
    while r.i < len(r.t):
        if r.t[r.i] == "\\":
            r.i += 2
        elif r.t[r.i] in "$`":
            r.dollar(body)
        else:
            r.i += 1


def _body(text, i, mark, tabs):
    """A heredoc's body read from text at i, up to its delimiter or the end, and where reading stopped."""
    lines = []
    while i < len(text):
        stop = text.find("\n", i)
        stop = len(text) if stop < 0 else stop
        line, i = text[i:stop], min(stop + 1, len(text))
        line = line.lstrip("\t") if tabs else line
        if line == mark:
            break
        lines.append(line + "\n")
    return "".join(lines), i


def commands(text):
    return _Reader(text).read()
