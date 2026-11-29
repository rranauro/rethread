"""What a Python script would change: the paths it writes, deletes or makes, and the commands it runs.

It is parsed, never run. A path is followed through names, joins and f-strings;
the parts only a run would know are UNKNOWN.
"""
import ast
import posixpath

from brain import UNKNOWN

MAKERS = {"Path", "PurePath", "PosixPath", "PurePosixPath", "str", "expanduser", "abspath", "realpath", "normpath", "fspath",
          "fsdecode", "sorted", "list", "set", "tuple", "reversed", "iter"}
SAME = {"resolve", "expanduser", "absolute", "as_posix", "strip", "rstrip", "lstrip"}
LISTERS = {"iterdir", "listdir", "scandir", "walk"}
GLOBBERS = {"glob", "rglob", "iglob"}
METHODS = {"write_text": "write", "write_bytes": "write", "unlink": "delete", "rmdir": "delete", "touch": "write",
           "mkdir": "mkdir", "chmod": "unsure", "symlink_to": "unsure", "hardlink_to": "unsure"}
FUNCTIONS = {  # of os and shutil: what each does to its arguments, in order
    "remove": ["delete"], "unlink": ["delete"], "rmdir": ["delete"], "removedirs": ["delete"], "rmtree": ["delete"],
    "truncate": ["unsure"], "chmod": ["unsure"], "chown": ["unsure"], "utime": ["write"], "mkdir": ["mkdir"], "makedirs": ["mkdir"],
    "rename": ["delete", "write"], "renames": ["delete", "write"], "replace": ["delete", "write"], "move": ["delete", "write"],
    "copy": [None, "write"], "copy2": [None, "write"], "copyfile": [None, "write"], "copytree": [None, "fill"],
    "symlink": [None, "unsure"], "link": [None, "unsure"], "unpack_archive": [None, "fill"],
}
MODULES = {"os", "shutil", "posix"}
RUNNERS = {"system", "popen", "run", "call", "check_call", "check_output", "Popen", "getoutput"}
MANY = 64


class Script(ast.NodeVisitor):
    """Reads one. Afterwards: changes [(op, path)], and commands it runs, as text or as a list of words.

    Raises SyntaxError where it isn't Python.
    """

    def __init__(self, text, argv=()):
        self.names = {"sys.argv": [UNKNOWN] + list(argv)}
        self.changes, self.commands = [], []
        self.defined = {}  # function name: its parameters' names
        self.calls = {}    # function name: the arguments given to each, so far as they are read
        tree = ast.parse(text)
        for node in ast.walk(tree):
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                self.defined[node.name] = [a.arg for a in node.args.args]
        # A function may be given a path below its definition, or a name set later in a
        # loop: the second reading knows what the first found.
        for _ in range(2):
            self.changes, self.commands = [], []
            self.visit(tree)

    def bind(self, target, values):
        if isinstance(target, (ast.Tuple, ast.List)):
            for t in target.elts:
                self.bind(t, values)
        elif isinstance(target, ast.Name):
            known = self.names.setdefault(target.id, [])
            known += [v for v in values[:MANY] if v not in known and len(known) < MANY]

    # --- what a name may hold -------------------------------------------------
    def paths(self, node):
        """Every path an expression may be."""
        out = self._paths(node)
        return out[:MANY] if out else [UNKNOWN]

    def _paths(self, node):
        if isinstance(node, ast.Constant):
            return [node.value] if isinstance(node.value, str) else [UNKNOWN]
        if isinstance(node, ast.Name):
            return self.names.get(node.id)
        if isinstance(node, (ast.List, ast.Tuple, ast.Set)):
            return [p for e in node.elts for p in self.paths(e)]
        if isinstance(node, ast.Starred):
            return self.paths(node.value)
        if isinstance(node, ast.IfExp):
            return self.paths(node.body) + self.paths(node.orelse)
        if isinstance(node, ast.JoinedStr):
            return self.joined([self.paths(v.value if isinstance(v, ast.FormattedValue) else v) for v in node.values], "")
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
            return self.joined([self.paths(node.left), self.paths(node.right)], "")
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Div):
            return self.joined([self.paths(node.left), self.paths(node.right)], "/")
        if isinstance(node, (ast.ListComp, ast.GeneratorExp, ast.SetComp)):
            for g in node.generators:
                self.bind(g.target, self.paths(g.iter))
            return self.paths(node.elt)
        if isinstance(node, ast.Subscript):
            return self.paths(node.value)
        if isinstance(node, ast.Attribute):
            if dotted(node) == "sys.argv":
                return self.names["sys.argv"]
            if node.attr == "parent":
                return [posixpath.dirname(p) or "." for p in self.paths(node.value)]
            return [UNKNOWN]
        if isinstance(node, ast.Call):
            return self.called(node)
        return [UNKNOWN]

    def called(self, node):
        name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
        on = node.func.value if isinstance(node.func, ast.Attribute) else None
        args = [self.paths(a) for a in node.args]
        if dotted(node.func) in ("Path.home", "pathlib.Path.home"):
            return ["~"]
        if name in ("Path", "PurePath", "PosixPath", "join", "joinpath"):
            if name == "joinpath":
                args = [self.paths(on)] + args
            return self.joined(args, "/") if args else ["."]
        if name in MAKERS and args:
            return args[0]
        if on is not None and name in SAME:
            return self.paths(on)
        if on is not None and name in ("with_name", "with_suffix", "with_stem", "replace", "format"):
            return [posixpath.join(posixpath.dirname(p), UNKNOWN) if p != UNKNOWN else p for p in self.paths(on)]
        if name in GLOBBERS:
            module = dotted(node.func).startswith("glob.") or on is None
            return args[0] if module and args else self.joined([self.paths(on)] + args[:1], "/")
        if name in LISTERS:
            return self.joined([self.paths(on) if name == "iterdir" else args[0] if args else ["."], [UNKNOWN]], "/")
        if name == "dirname" and args:
            return [posixpath.dirname(p) or "." for p in args[0]]
        return [UNKNOWN]

    @staticmethod
    def joined(parts, sep):
        out = [""]
        for part in parts:
            new = []
            for a in out:
                for b in part:
                    if sep and b.startswith("/"):
                        new.append(b)
                    elif sep and a:
                        new.append(a.rstrip("/") + "/" + (b.rsplit("/", 1)[-1] if UNKNOWN in b else b))
                    else:
                        new.append(a + b)
            out = new[:MANY]
        return out

    # --- what it does -----------------------------------------------------------
    def visit_Assign(self, node):
        for target in node.targets:
            self.bind(target, self.paths(node.value))
        self.generic_visit(node)

    def visit_AnnAssign(self, node):
        if node.value:
            self.bind(node.target, self.paths(node.value))
        self.generic_visit(node)

    def visit_NamedExpr(self, node):
        self.bind(node.target, self.paths(node.value))
        self.generic_visit(node)

    def visit_For(self, node):
        self.bind(node.target, self.paths(node.iter))
        self.generic_visit(node)

    def visit_comprehension(self, node):
        self.bind(node.target, self.paths(node.iter))
        self.generic_visit(node)

    def change(self, op, node):
        self.changes += [(op, p) for p in self.paths(node)]

    def visit_Call(self, node):
        self.generic_visit(node)
        method = isinstance(node.func, ast.Attribute)
        name = node.func.attr if method else getattr(node.func, "id", "")
        module = dotted(node.func.value) if method else ""
        for param, arg in zip(self.defined.get(name, []), node.args):
            self.bind(ast.Name(id=param), self.paths(arg))
        for k in node.keywords:
            if k.arg in self.defined.get(name, []):
                self.bind(ast.Name(id=k.arg), self.paths(k.value))
        if name == "open":
            on_path = method and module not in ("io", "codecs", "os", "gzip", "builtins")
            rest = node.args if on_path else node.args[1:]
            given = [k.value for k in node.keywords if k.arg == "mode"] or rest[:1]
            mode = given[0].value if given and isinstance(given[0], ast.Constant) else "w" if given else "r"
            if set(str(mode)) & set("wax+") and (on_path or node.args):
                self.change("create" if "x" in str(mode) else "write", node.func.value if on_path else node.args[0])
        elif name in RUNNERS and (module in ("os", "subprocess") or not method):
            for arg in node.args[:1]:
                if isinstance(arg, (ast.List, ast.Tuple)):
                    self.commands.append([p for e in arg.elts for p in self.paths(e)])
                else:
                    self.commands += [p for p in self.paths(arg) if p != UNKNOWN]
        elif name in FUNCTIONS and (module in MODULES or not method):
            for op, arg in zip(FUNCTIONS[name], node.args):
                if op:
                    self.change(op, arg)
        elif method and name in METHODS:
            self.change(METHODS[name], node.func.value)
        elif method and (name == "rename" or name == "replace" and len(node.args) == 1):
            self.change("delete", node.func.value)
            for arg in node.args[:1]:
                self.change("write", arg)


def dotted(node):
    if isinstance(node, ast.Name):
        return node.id
    return f"{dotted(node.value)}.{node.attr}" if isinstance(node, ast.Attribute) else ""
