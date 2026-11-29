"""What one shell command on the Mac would do to the rethread folder, as far as reading it can tell."""
import itertools
import os
import posixpath
import re

import brain
import pyscript
import shell

# Programs that only read the paths they are given.
READERS = set("""cat head tail less more grep egrep fgrep rg ls stat file wc diff cmp cksum md5 md5sum shasum
sha1sum sha256sum pdfinfo awk gawk cut tr nl comm column jq tree du df realpath readlink basename dirname test [ [[
echo printf strings xxd od hexdump pwd date uname true false : unset shift return exit break continue wait sleep type
which whoami id case select function open pbcopy tac rev paste join fold fmt look bat zgrep zcat gzcat lsof ps
seq expr let trap getopts printenv hostname source . in""".split())
DELETERS = {"rm", "rmdir", "unlink", "shred", "trash", "srm"}
WRITERS = {"tee", "touch", "ed", "ex", "vi", "vim", "nano"}
# They may do more than write text: empty or remove the file, or change who may read it.
MARKERS = {"chmod", "chown", "chgrp", "chflags", "xattr", "setfacl", "truncate", "patch"}
COPIERS = {"cp", "mv", "ln", "install", "rsync", "scp", "ditto"}
SHELLS = {"sh", "bash", "zsh", "dash", "ksh"}
SCRIPTS = {"python": "-c", "python3": "-c", "node": "-e", "ruby": "-e", "perl": "-e", "osascript": "-e", "php": "-r"}
WRAPPERS = {"sudo", "nohup", "nice", "time", "timeout", "gtimeout", "stdbuf", "exec", "builtin", "command", "env",
            "caffeinate", "ionice"}
ASSIGNERS = {"export", "local", "declare", "readonly", "typeset"}
GIT_READS = {"status", "log", "diff", "show", "blame", "grep", "ls-files", "ls-tree", "ls-remote", "rev-parse", "rev-list",
             "describe", "cat-file", "shortlog", "reflog", "check-ignore", "diff-tree", "for-each-ref", "merge-base", "name-rev",
             "whatchanged", "count-objects", "var", "version", "help", "clone", "archive"}
GIT_LISTS = {"branch", "remote", "tag", "worktree"}  # they read where they are given nothing
# What a script does to change a file. `rename`/`replace` count only where they
# can't be a string's own.
SCRIPT_WRITES = re.compile(
    r"""write_text|write_bytes|\.unlink\(|\.touch\(|os\.(remove|rename|replace|unlink|rmdir|truncate|chmod|system|popen)
    |shutil\.|\.rename\(|rmtree|subprocess|writeFile|appendFile|unlinkSync|rmSync|renameSync|copyFile
    |File\.(write|delete|rename|open)|FileUtils|unlink\b|system\(|exec\(|`""", re.X)
LITERAL = re.compile(r"""(['"])((?:\\.|(?!\1)[^\\])*)\1""", re.S)
OPEN = re.compile(r"""open\(\s*(?P<path>[^,()]+|[^,()]*\([^()]*\)[^,()]*),\s*(?:mode\s*=\s*)?(['"])(?P<mode>[rwaxbt+]+)\2""")
PATH_WRITE = re.compile(
    r"""Path\(\s*(['"])(?P<path>[^'"]+)\1\s*\)\.(write_text|write_bytes|unlink|touch|rename)\(""")
MANY = 64  # values of one word looked at before it counts as unknown
DESCRIPTOR = re.compile(r"[0-9]+-?|-")  # what >& takes to send one output to another, not to a file; bash reads ASCII digits only


def stdout(fd):
    """Whether a redirect's descriptor number is standard output: none named, or 1, zero-padded or not."""
    return fd == "" or fd.lstrip("0") == "1"


class State:
    """What a shell carries from one command to the next."""

    def __init__(self, cwds, filing):
        self.cwds = tuple(cwds)
        # $$ is one number throughout a command, subshells included: what a temporary name is made from.
        self.vars = {"HOME": [brain.HOME], "$": ["$$"]}
        self.noclobber = False
        self.before = ()     # where cd - goes back to
        self.filing = filing

    def copy(self):
        other = State(self.cwds, self.filing)
        other.vars, other.noclobber, other.before = dict(self.vars), self.noclobber, self.before
        return other

    def after(self, child):
        """This shell once another that began as its copy has ended: the filing lock is the Mac's, not the shell's."""
        self.filing = self.filing and child.filing
        return self


class Pipe:
    """What may be piped into a command: guarded paths named, and text written."""

    def __init__(self, paths=(), texts=()):
        self.paths, self.texts = list(paths), list(texts)

    def __add__(self, other):
        return Pipe(self.paths + other.paths, self.texts + other.texts)


class Reading:
    """Reads one command. Afterwards: refusals, creations, and what it did with the lock."""

    def __init__(self, text, filing, cwds=brain.STARTS, local=False):
        """local: the command runs on the machine the hook runs on, as in Claude Code, so a file it names can be read."""
        self.state = State(cwds, filing)
        self.local = local
        self.refusals = []   # reasons, in order, once each
        self.creations = []  # (path, text or None) of each new file in raw/
        self.lock = []       # what was done with it, in order: lock and backup (where they surely were), unlock
        self.copies = {}     # each file it leaves in the folder's scripts/: (name, *forms) -> bytes, or None
        self.script(text, top=True)
        for (name, *_), data in self.copies.items():
            if data is None or not brain.shipped(name, data):
                self.refuse(brain.WHY["scripts"])

    # --- what is found -------------------------------------------------------
    def refuse(self, why):
        if why not in self.refusals:
            self.refusals.append(why)

    def effect(self, op, path, text=None, exact=None):
        """The command does op to path; exact is the bytes it writes there, where they are surely known."""
        for zone in sorted(self.zones(path)):
            if zone == "scripts" and self.copy_to(op, path, exact):
                continue
            why = brain.why_not(op, zone, self.state.filing)
            if why:
                self.refuse(why)
            elif zone == "raw" and op == "create":
                self.creations.append((path, text))

    def copy_to(self, op, path, exact):
        """Whether op on a file in scripts/ is judged by what the whole command leaves there (#125).

        Any of its writes may be the one that runs, so a file's bytes are known
        only where every write the command may make there agrees. A file is
        removed only by a rename into the copy, which copy() makes itself.
        """
        key = self.copy_key(path)
        if key is None or op not in ("create", "write"):
            return False
        self.copies[key] = exact if self.copies.get(key, exact) == exact else None
        return True

    def renames(self, sources, dest):
        """The files this command wrote in scripts/ that a mv takes to a file in it: source -> bytes."""
        into, key = self.copy_key(dest), self.copy_key(sources[0]) if len(sources) == 1 else None
        if into is None or key not in self.copies:
            return {}
        return {sources[0]: self.copies.pop(key)}

    def copy_key(self, path):
        """What a file directly in scripts/ is known by while the command is read, or None."""
        if brain.copy_name(path, self.state.cwds) is None:
            return None
        return (posixpath.basename(path), *brain.normal(path, self.state.cwds))

    def zones(self, path):
        return brain.zones(path, self.state.cwds)

    # --- running it ----------------------------------------------------------
    def script(self, text, top=False):
        try:
            cmds = shell.commands(text)
        except (shell.Unreadable, RecursionError, IndexError) as e:
            return self.unreadable(text, e)
        self.run(cmds, self.proven(cmds) if top else ())

    def unreadable(self, text, why):
        """A command the shell couldn't run either; refused if it names a guarded place and may change it."""
        words = [w for w in re.split(r"[\s'\"`;|&()<>]+", text) if w]
        if any(map(self.zones, words)) and (">" in text or any(
                posixpath.basename(w) in DELETERS | WRITERS | MARKERS | COPIERS | SHELLS | set(SCRIPTS) | {"sed", "git", "find", "dd", "mkdir"}
                for w in words)):
            self.refuse(f"this command couldn't be read ({why}), and it names the rethread folder. Send it as simpler commands.")

    def sub(self, read):
        """Read something in a shell of its own."""
        self.state, saved = self.state.copy(), self.state
        read()
        self.state = saved.after(self.state)

    def child(self, text):
        """A script run by a new shell, which takes no options from this one."""
        def read():
            self.state.noclobber = False
            self.script(text)
        self.sub(read)

    def run(self, cmds, proven=()):
        pipe = Pipe()
        groups = []  # for each loop, subshell or braces: (what is piped in, what it may write, State or None)
        for n, cmd in enumerate(cmds):
            opens = [k for k in cmd.keywords if k in ("while", "until", "{")] + ["for"] * (
                bool(cmd.words) and cmd.words[0].literal in ("for", "select"))
            if cmd.mark == "open":
                opens.append("(")
            for mark in opens:
                groups.append((pipe, Pipe(), self.state.copy() if mark == "(" else None))
            wrote = Pipe()
            for _ in range(sum(k in ("done", "}") for k in cmd.keywords) + (cmd.mark == "close")):
                if groups:
                    _, wrote, state = groups.pop()
                    self.state = state.after(self.state) if state else self.state
            if not cmd.mark:
                wrote = wrote + self.simple(cmd, pipe, n in proven)
            if groups:
                inside, so_far, state = groups[-1]
                groups[-1] = (inside, so_far + wrote, state)
            if cmd.after in ("|", "|&"):
                pipe = pipe + wrote
            else:
                pipe = groups[-1][0] if groups else Pipe()

    @staticmethod
    def proven(cmds):
        """The numbers of the commands that this whole call's success proves succeeded.

        A call that fails has no PostToolUse (#1). So each is the last, or has
        nothing after it but &&, and nothing before it that could skip it.
        """
        out = set()
        for n in range(len(cmds) - 1, -1, -1):
            cmd = cmds[n]
            last = n == len(cmds) - 1
            if cmd.mark or cmd.keywords or cmd.after not in (("", ";") if last else ("&&",)):
                break
            if n == 0 or cmds[n - 1].after in (";", "&&"):
                out.add(n)
        return out if not any(c.mark or c.keywords for c in cmds) else set()

    def helper(self, argv):
        """(name, args) if this runs one of rethread's own programs, else (None, [])."""
        if argv[:1] and (argv[0] in SHELLS or argv[0] in SCRIPTS):
            argv = argv[1:]
        if not argv:
            return None, []
        return brain.helper(argv[0], self.state.cwds), argv[1:]

    def values(self, word):
        """Every text a word may come to, with UNKNOWN where only the shell can tell."""
        options = []
        for kind, value in word.parts:
            if kind == "text":
                options.append([value])
            elif kind == "var" and value == "PWD":
                options.append(list(self.state.cwds))
            elif kind == "var":
                options.append(self.state.vars.get(value) or [brain.UNKNOWN])
            else:
                options.append([brain.UNKNOWN])
        out = []
        for parts in itertools.product(*options):
            whole = "".join(parts)
            out += [whole] if word.quoted else itertools.islice(braces(whole), MANY + 1)
            if len(out) > MANY:
                return [brain.UNKNOWN]
        return out

    def assign(self, text):
        """NAME=value, for each value it may have."""
        names = [v.partition("=") for v in text]
        self.state.vars[names[0][0].rstrip("+")] = [value for _, _, value in names]

    def simple(self, cmd, pipe, proven):
        """One simple command; what it may write to a pipe."""
        for word in cmd.words + [w for _, w in cmd.redirects]:
            for kind, value in word.parts:
                if kind == "sub":
                    self.sub(lambda: self.run(value))
        words = list(cmd.words)
        while words and re.match(r"[A-Za-z_]\w*\+?=", self.values(words[0])[0]):
            self.assign(self.values(words.pop(0)))
        argv = [v for n, w in enumerate(words) for v in (self.values(w) if n else self.values(w)[:1])]
        given = next(((op, w) for op, w in cmd.redirects if op in ("<<", "<<-", "<<<")), None)
        stdin = given[1].text if given else None
        self.redirects(cmd, given if argv == ["cat"] else None)
        if argv and argv[0] in ASSIGNERS:
            for w in words[1:]:
                if "=" in w.text:
                    self.assign(self.values(w))
        elif argv:
            self.program(argv, stdin, pipe, proven)
        wrote = Pipe(a for a in argv[1:] if self.zones(a))
        if argv[:1] == ["cat"] and stdin is not None:
            wrote.texts.append(stdin)
        elif argv[:1] in (["echo"], ["printf"]):
            wrote.texts.append(" ".join(argv[1:]))
        return wrote

    def redirects(self, cmd, given):
        """Each file it writes; given is cat's input, (operator, Word), whose text it writes if it writes one file."""
        # One output sent to another, closed or moved (2>&1, >&-, 1>&2-) writes no file (#158).
        moved, targets = False, []
        for op, w in cmd.redirects:
            values = self.values(w) if op == ">&" else []
            if values and all(DESCRIPTOR.fullmatch(v) for v in values):
                # cat's own output is sent elsewhere (>&2, 01>&2) or moved away and closed (3>&1-).
                moved = moved or stdout(w.fd) or any(len(v) > 1 and v.endswith("-") and stdout(v[:-1]) for v in values)
            elif op in (">", ">>", ">|", "<>", "&>", "&>>", ">&"):
                targets.append((op, w))
        # Where cat's own output is sent elsewhere, in either order, the file may not get the heredoc:
        # its bytes are taken as unknown, which refuses a copy rather than letting one through.
        text = given[1].text if given and len(targets) == 1 and not moved else None
        # A quoted heredoc is written as it is, so its bytes are known, where it is
        # cat's only input and its output goes to the one file.
        inputs = [w for op, w in cmd.redirects if op in ("<", "<<", "<<-", "<<<", "<&", "<>") and w.fd in ("", "0")]
        exact = text.encode() if text is not None and given[0] != "<<<" and given[1].quoted and inputs == [given[1]] \
            and targets[0][1].fd in ("", "1") else None
        for op, word in targets:
            for path in self.values(word):
                new = op in (">", "&>") and self.state.noclobber
                self.effect("create" if new else "write", path, text, exact if op in (">", ">|") else None)

    def program(self, argv, stdin, pipe, proven=False):
        while posixpath.basename(argv[0]) in WRAPPERS:
            argv = unwrap(argv)
            if not argv:
                return
        name, args = posixpath.basename(argv[0]), argv[1:]
        helper, given = self.helper(argv)
        own = skip(args, ()) if name in SHELLS else []
        if own and self.copier(own[0]):
            # The plugin's copy-scripts, which copies the plugin's scripts into the folder it is given: the
            # rethread folder's root, and nothing else (AGENTS.md, Scripts). Judged before the rethread folder's own
            # programs, since the plugin's folder may itself have a rethread folder's name.
            if len(own) != 2 or any(brain.inside(f) != [] for f in brain.normal(own[1], self.state.cwds) or [None]):
                self.unsure(f"{name} copy-scripts", own[1:])  # judged by what it is given: the script is known
        elif helper:
            self.run_helper(helper, given, proven)
        elif name == "set":
            self.set(args)
        elif name in ("cd", "pushd"):
            self.cd([a for a in args if not a.startswith("-") or a == "-"])
        elif name == "popd":
            self.state.cwds, self.state.before = self.state.before, self.state.cwds
        elif name in ("for", "select"):
            self.state.vars.update({a: args[2:] or [brain.UNKNOWN] for a in args[:1]})
        elif name == "read":
            for a in args:
                self.state.vars[a] = [p + "/" + brain.UNKNOWN for p in pipe.paths] or [brain.UNKNOWN]
        elif name == "eval":
            self.script(" ".join(args))
        elif name == "xargs":
            self.xargs(args, pipe)
        elif name in SHELLS or name in SCRIPTS:
            self.interpreter(name, args, pipe.texts if stdin is None else [stdin])
        elif name == "git":
            self.git(args)
        elif name == "find":
            self.find(args)
        elif name in DELETERS:
            self.all("delete", args)
        elif name == "mkdir":
            self.all("mkdir", args)
        elif name in COPIERS:
            self.copy(name, args)
        elif name in ("sed", "gsed"):
            if any(re.match(r"-[a-zA-Z]*i|--in-place", a) for a in args):
                self.all("write", args)
        elif name == "sort":
            self.all("write", option(args, "-o", "--output"))
        elif name == "unzip":
            self.unzip(args)
        elif name in ("tar", "gtar", "bsdtar"):
            self.tar(args)
        elif name == "dd":
            self.all("write", [a[3:] for a in args if a.startswith("of=")])
        elif name == "pdftotext" and len(args) > 1:
            self.all("write", args[-1:])
        elif name in READERS and not (name in ("awk", "gawk") and "inplace" in args):
            pass
        elif name in WRITERS:
            self.all("write", args)
        elif name in MARKERS:
            self.all("unsure", args)
        else:  # a program this doesn't know may change what it is given
            self.unsure(name, args)

    def all(self, op, args):
        for a in args:
            if a and not a.startswith("-"):
                self.effect(op, a)

    # --- programs ------------------------------------------------------------
    def run_helper(self, name, args, proven):
        verb = args[0] if name == "scripts/filing" and args else ""
        if verb == "unlock":
            self.lock.append(verb)
            self.state.filing = False
        elif verb in ("lock", "backup") and proven:
            self.lock.append(verb)
            self.state.filing = self.state.filing or verb == "lock"
        elif name == "scripts/archive-file" and "--name-only" not in args:
            why = brain.why_not("archive", "archive", self.state.filing)
            if why:
                self.refuse(why)

    def set(self, args):
        for n, a in enumerate(args):
            if a in ("-o", "+o") and args[n + 1:n + 2] == ["noclobber"]:
                self.state.noclobber = a == "-o"
            elif re.fullmatch(r"[-+][a-zA-Z]*C[a-zA-Z]*", a):
                self.state.noclobber = a[0] == "-"

    def cd(self, args):
        was = self.state.cwds
        if not args:
            self.state.cwds = (brain.HOME,)
        elif args[0] == "-":
            self.state.cwds = self.state.before
        else:
            found = tuple(dict.fromkeys(f for a in args for f in brain.normal(a, was)))
            self.state.cwds = found if len(found) <= MANY else ()
        self.state.before = was

    def xargs(self, args, pipe):
        rest = skip(args, ("-I", "-n", "-P", "-L", "-d", "-s", "-a", "-E"))
        mark = option(args[:len(args) - len(rest)], "-I")
        if mark and rest:
            rest = [p for a in rest for p in (pipe.paths if a == mark[0] and pipe.paths else [a])]
        elif rest:
            rest = rest + pipe.paths
        if rest:
            self.program(rest, None, Pipe())

    def unsure(self, name, args):
        """A program that may change what it is given."""
        known = len(self.refusals)
        self.all("unsure", args + [a.partition("=")[2] for a in args if "=" in a])
        if len(self.refusals) > known:
            self.refuse(f"it isn't known whether {name} changes a file it is given. To read one with it, copy the "
                        "file to /tmp and give it the copy.")

    def interpreter(self, name, args, texts):
        """A shell or another language: what it runs is given with a flag, or read from its input."""
        python = name.startswith("python")
        read = self.child if name in SHELLS else self.python if python else self.opaque
        flag = r"-[a-zA-Z]*" + ("c" if name in SHELLS else SCRIPTS[name][1]) if name in SHELLS or name == "perl" \
            else re.escape(SCRIPTS[name])
        for n, a in enumerate(args):
            if re.fullmatch(flag, a):
                for text in args[n + 1:n + 2]:
                    read(text)
                # perl -pi changes the files after it, and its script may remove them.
                if name == "perl" and any(re.fullmatch(r"-[a-z]*i[a-z.]*", b) for b in args):
                    self.all("unsure", args[n + 2:])
                return
        own = skip(args, ())
        if args[:1] == ["-"] and python:
            own = []
        if own:  # a script file, whose text isn't here
            return self.unsure(" ".join([name, posixpath.basename(own[0])]), args)
        for text in texts:
            self.python(text, args[1:]) if python else read(text)

    def copier(self, path):
        """Whether a script file is the plugin's copy-scripts, where the hook can read it (#171).

        It copies the files beside it, so it must be in the plugin's own scripts/, as well as its bytes.
        """
        if not self.local or posixpath.basename(path) != "copy-scripts":
            return False
        forms = [path] if path.startswith("/") else [os.path.expanduser(f) for f in brain.normal(path, self.state.cwds)]
        for form in forms:
            try:
                if os.path.realpath(os.path.dirname(form)) != os.path.realpath(brain.SHIPPED):
                    continue
                with open(form, "rb") as f:
                    if brain.shipped("copy-scripts", f.read()):
                        return True
            except OSError:
                continue
        return False

    def python(self, text, argv=()):
        try:
            script = pyscript.Script(text, argv)
        except (SyntaxError, ValueError, RecursionError):
            return self.opaque(text)
        for op, path in script.changes:
            self.effect(op, path)
        for command in script.commands:
            if isinstance(command, list):
                self.sub(lambda: self.program(command, None, Pipe()) if command else None)
            else:
                self.child(command)

    def opaque(self, text):
        """A script it can't parse: the paths it names, and whether it changes files."""
        def writes(m):
            return set(m["mode"]) & set("wax+")
        rest = text
        for m in OPEN.finditer(text):
            paths = [p for _, p in LITERAL.findall(m["path"])]
            if writes(m):
                for p in paths:
                    self.effect("create" if "x" in m["mode"] else "write", p)
            if paths or not writes(m):  # else a name, judged below with every path in the script
                rest = rest.replace(m[0], "", 1)
        for m in PATH_WRITE.finditer(rest):
            self.effect(pyscript.METHODS.get(m[3], "unsure"), m["path"])
            rest = rest.replace(m[0], "", 1)
        if not any(map(writes, OPEN.finditer(rest))) and not SCRIPT_WRITES.search(rest):
            return
        literals = [p for _, p in LITERAL.findall(rest) if "\n" not in p]
        for p in literals:
            self.effect("unsure", p)
        # Joined from parts: the root in one literal, a folder's name in another.
        if any("root" in self.zones(p) for p in literals):
            for p in literals:
                self.effect("unsure", posixpath.join(brain.ROOT, p.lstrip("/")))

    def git(self, args):
        valued = ("-C", "-c", "--git-dir", "--work-tree")
        rest = skip(args, valued)
        where = option(args[:len(args) - len(rest)], "-C") or ["."]
        if not rest or not any(brain.checkout(w, self.state.cwds) for w in where):
            return
        verb, given = rest[0], rest[1:]
        operands = [a for a in given if not a.startswith("-")]
        reads = verb in GIT_READS or verb in GIT_LISTS and operands[:1] in ([], ["list"], ["show"], ["get-url"]) or \
            verb == "stash" and given[:1] in (["list"], ["show"]) or verb == "config" and any(
                a in ("--global", "--system", "--list", "-l", "get", "list") or a.startswith("--get") for a in given)
        if not reads:
            self.refuse(brain.WHY["run"])

    def find(self, args):
        paths = list(itertools.takewhile(lambda a: not a.startswith(("-", "(", "!")), args)) or ["."]
        for n, a in enumerate(args):
            if a == "-delete":
                self.all("delete", paths)
            elif a in ("-exec", "-execdir", "-ok", "-okdir"):
                run = list(itertools.takewhile(lambda b: b not in (";", "+"), args[n + 1:]))
                if run:
                    self.program([p for b in run for p in (paths if b == "{}" else [b])], None, Pipe())
            elif a.startswith("-fprint"):
                self.all("write", args[n + 1:n + 2])

    def copy(self, name, args):
        flags = [a for a in args if a.startswith("-")]
        short = "".join(f for f in flags if not f.startswith("--"))
        target = option(args, "-t", "--target-directory")
        paths = [a for n, a in enumerate(args) if not a.startswith("-") and args[n - 1:n] != ["-t"]]
        sources, dest = (paths, target[0]) if target else (paths[:-1], paths[-1] if paths else "")
        only_new = "n" in short and name in ("cp", "mv") or \
            any(f in ("--no-clobber", "--update=none", "--ignore-existing") for f in flags)
        moved = self.renames(sources, dest) if name == "mv" and not only_new else {}
        if name == "mv" or "--remove-source-files" in flags:
            self.all("delete", [s for s in sources if s not in moved])
        if not dest:
            return
        whole = name in ("rsync", "ditto") or name == "cp" and set(short) & set("rRa") or "--recursive" in flags
        # One that leaves a link, or sets who may read it, isn't only a write.
        more = name in ("ln", "install") or name == "cp" and (set(short) & set("slPd") or any(
            f in ("--symbolic-link", "--link", "--no-dereference") for f in flags))
        # What lands in a folder is judged, where it is known to be one.
        folder = not self.zones(dest) or dest.endswith("/") or brain.folder(dest, self.state.cwds)
        for s in sources:
            into = posixpath.join(dest, posixpath.basename(s.rstrip("/"))) if folder else dest
            if name == "rsync" and s.endswith("/") or posixpath.basename(s) == ".":
                into = dest  # its contents, not itself
            self.effect("create" if only_new else "fill" if whole else "unsure" if more else "write", into,
                        exact=moved.get(s))
        if any(f.startswith("--delete") for f in flags):
            self.effect("delete", dest)

    def unzip(self, args):
        if not any(re.match(r"-[a-zA-Z]*[lpztvZ]", a) for a in args):
            self.all("fill", option(args, "-d") or self.state.cwds)

    def tar(self, args):
        mode = args[0] if args else ""
        if "x" in mode or "--extract" in args:
            self.all("fill", option(args, "-C", "--directory") or self.state.cwds)
        elif "c" in mode:
            self.all("write", option(args, "-f", "--file") or args[1:2])


def skip(args, valued):
    """What follows a program's own options, some of which take a value."""
    n = 0
    while n < len(args) and args[n].startswith("-"):
        n += 2 if args[n] in valued else 1
    return args[n:]


def option(args, *names):
    """The values given to an option, as -o value, -ovalue or --option=value."""
    out = []
    for n, a in enumerate(args):
        for name in names:
            if a == name:
                out += args[n + 1:n + 2]
            elif name.startswith("--") and a.startswith(name + "="):
                out.append(a[len(name) + 1:])
            elif not name.startswith("--") and a.startswith(name) and not a.startswith("--"):
                out.append(a[len(name):])
    return out


def unwrap(argv):
    """The command a wrapper runs."""
    name, rest = posixpath.basename(argv[0]), skip(argv[1:], ("-u", "-C", "-S", "-k", "-s", "-g"))
    while name == "env" and rest and "=" in rest[0]:
        rest = rest[1:]
    return rest[1:] if name in ("timeout", "gtimeout") else rest


def braces(text):
    m = re.search(r"\{([^{}]*,[^{}]*)\}", text)
    if not m:
        yield text
        return
    for part in m[1].split(","):
        yield from braces(text[:m.start()] + part + text[m.end():])
