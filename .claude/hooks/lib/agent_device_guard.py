#!/usr/bin/env python3
"""Name the first command in a shell string that reaches a device, a running
app or the shared local stack. Prints it, or nothing.

The rule is .claude/skills/validate-issue/flutter-lens.md §0. Only a word in
command position counts, so `grep "flutter run"` and a heredoc written to a
file stay allowed. This stops accidents; it is not a sandbox: a script the
agent writes and then runs is not opened.

Usage: agent_device_guard.py   (command on stdin, its directory in GUARD_CWD)
"""
import os
import re
import sys

KEYWORDS = {"if", "then", "else", "elif", "do", "while", "until", "!", "{", "(", "time"}
# Wrapper -> its options that take a value.
WRAPPERS = {
    "sudo": {"-u", "-g"}, "nohup": set(), "command": set(), "exec": {"-a"},
    "env": {"-u", "-C", "-S"}, "nice": {"-n"}, "caffeinate": {"-t", "-w"},
    "timeout": {"-s", "-k", "--signal", "--kill-after"},
    "gtimeout": {"-s", "-k", "--signal", "--kill-after"},
    "xargs": {"-I", "-n", "-P", "-L", "-s", "-E", "-d"}, "xvfb-run": {"-n", "-s"},
    "arch": set(), "stdbuf": {"-i", "-o", "-e"},
}
SHELLS = {"bash", "sh", "zsh"}
ASSIGN_RE = re.compile(r"^([A-Za-z_]\w*)=(.*)$", re.S)
HEREDOC_RE = re.compile(r"<<-?[ \t]*(['\"]?)(\w+)\1([^\n]*)\n(.*?)(?:\n[ \t]*\2[ \t]*(?=\n|$)|\Z)", re.S)
DEVICE_SUITE_RE = re.compile(r"(^|/)(integration_test|test/manual)(/|$)")
FLUTTER_DEVICE = {"run", "drive", "install", "attach", "logs", "screenshot"}
FLUTTER_VALUE = {"-d", "--device-id"}
ALWAYS = {"scrcpy", "ios-deploy", "cfgutil", "iproxy", "idb", "idb_companion"}
# Tools whose harmless uses are few enough to list; anything else is a device.
READ_ONLY = {
    "adb": {"devices", "version", "help", "--version"},
    "emulator": {"-list-avds", "-version", "-help", "-accel-check"},
    "avdmanager": {"list"},
    "patrol": {"--version", "--help", "help"},
    "patrol_cli": {"--version", "--help", "help"},
    "maestro": {"--version", "--help", "help", "check-syntax"},
    "simctl": {"list", "help"},
    "devicectl": {"list", "help", "--help", "--version"},
    "xctrace": {"list", "help", "version"},
}
XCODEBUILD_VALUE = {"-scheme", "-target", "-configuration", "-workspace", "-project"}
MISE_SAFE = {"local_status", "local_build"}
MISE_DEVICE_RE = re.compile(r"^(e2e_test|emulator\w*|local_\w+|test_local_name_server)$")
SCRIPTS = {"flutter-machine.sh", "sim_up.sh", "run_dev.sh", "ui_smoke_ios.sh"}
STACK_SAFE_RE = re.compile(r"^(test_\w+_scripts|preflight|android_sdk)\.sh$")
COMPOSE_SAFE = {"ps", "logs", "config", "images", "top", "ls", "version", "port", "build", "pull"}
COMPOSE_VALUE = {"-f", "--file", "-p", "--project-name", "--env-file", "--profile", "--project-directory"}
DOCKER_CHANGES = {"start", "stop", "restart", "kill", "rm", "pause", "unpause", "exec", "attach"}
DOCKER_GROUPS = {"container", "volume", "network", "system"}
DOCKER_GROUP_CHANGES = DOCKER_CHANGES | {"prune", "disconnect"}


def split_segments(cmd):
    """Split on unquoted ; | & and newlines; drop shell comments."""
    segments, start, quote, esc, i, n = [], 0, None, False, 0, len(cmd)
    while i < n:
        c = cmd[i]
        if esc:
            esc = False
            i += 1
            continue
        if quote:
            if c == "\\" and quote == '"':
                esc = True
            elif c == quote:
                quote = None
            i += 1
            continue
        if c in "\"'":
            quote = c
            i += 1
            continue
        if c == "\\":
            esc = True
            i += 1
            continue
        if c == "#" and (i == 0 or cmd[i - 1].isspace()):
            segments.append(cmd[start:i])
            nl = cmd.find("\n", i)
            i = n if nl == -1 else nl + 1
            start = i
            continue
        if c in ";|&\n":
            segments.append(cmd[start:i])
            i += 1
            while i < n and cmd[i] in ";|&":
                i += 1
            start = i
            continue
        i += 1
    segments.append(cmd[start:])
    return [s for s in segments if s.strip()]


def tokenize(segment):
    tokens, value, started, quote, esc, i, n = [], "", False, None, False, 0, len(segment)
    while i < n:
        c = segment[i]
        if esc:
            value += c
            esc = False
            started = True
            i += 1
            continue
        if quote:
            if c == quote:
                quote = None
                i += 1
                continue
            if quote == '"' and c == "\\":
                esc = True
                i += 1
                continue
            value += c
            started = True
            i += 1
            continue
        if c in "\"'":
            quote = c
            started = True
            i += 1
            continue
        if c == "\\":
            esc = True
            i += 1
            continue
        if c.isspace():
            if started:
                tokens.append(value)
                value, started = "", False
            i += 1
            continue
        value += c
        started = True
        i += 1
    if started:
        tokens.append(value)
    return tokens


def resolve(cwd, path):
    path = os.path.expanduser(path)
    if not os.path.isabs(path):
        path = os.path.join(cwd, path)
    return os.path.normpath(path)


def words(tokens, value_options=frozenset()):
    """The tokens that are neither options nor an option's value."""
    out, skip = [], False
    for token in tokens:
        if skip:
            skip = False
        elif token in value_options:
            skip = True
        elif not token.startswith("-"):
            out.append(token)
    return out


def substitutions(text):
    """Bodies of $(...) and `...`, which run even inside double quotes."""
    bodies, i, single = [], 0, False
    double = False
    while i < len(text):
        c = text[i]
        if c == "\\" and not single:
            i += 2
            continue
        if c == "'" and not double:
            single = not single
        elif c == '"' and not single:
            double = not double
        elif not single and text.startswith("$(", i):
            depth, j = 1, i + 2
            while j < len(text) and depth:
                depth += {"(": 1, ")": -1}.get(text[j], 0)
                j += 1
            bodies.append(text[i + 2:j - 1])
            i = j
            continue
        elif not single and c == "`":
            j = text.find("`", i + 1)
            j = len(text) if j == -1 else j
            bodies.append(text[i + 1:j])
            i = j
        i += 1
    return bodies


def strip_heredocs(cmd):
    """Drop heredoc bodies; return those that are fed to a shell."""
    fed = []

    def drop(match):
        line = cmd[cmd.rfind("\n", 0, match.start()) + 1:match.start()]
        segments = split_segments(line)
        tokens = unwrap(tokenize(segments[-1])) if segments else []
        if tokens and os.path.basename(tokens[0]) in SHELLS:
            fed.append(match.group(4))
        return match.group(3)

    return HEREDOC_RE.sub(drop, cmd), fed


def unwrap(tokens):
    """Peel keywords, NAME=value prefixes and wrappers such as `mise exec --`."""
    while tokens:
        head = tokens[0]
        if head in KEYWORDS or ASSIGN_RE.match(head):
            tokens = tokens[1:]
        elif head.startswith("("):
            tokens = [head.lstrip("("), *tokens[1:]]
        elif os.path.basename(head) == "mise" and words(tokens[1:], {"-C", "--cd"})[:1] in (["exec"], ["x"]):
            if "--" not in tokens:
                return []
            tokens = tokens[tokens.index("--") + 1:]
        elif os.path.basename(head) == "perl" and len(tokens) > 2 and tokens[1] == "-e" and "exec @ARGV" in tokens[2]:
            tokens = tokens[3:]  # the macOS stand-in for `timeout`
        elif os.path.basename(head) in WRAPPERS:
            name, i = os.path.basename(head), 1
            while i < len(tokens) and tokens[i].startswith("-"):
                i += 2 if tokens[i] in WRAPPERS[name] else 1
            if name in ("timeout", "gtimeout"):
                i += 1  # the duration
            tokens = tokens[i:]
        elif os.path.basename(head) == "xcrun":
            i = 1
            while i < len(tokens) and tokens[i].startswith("-"):
                i += 2 if tokens[i] in ("--sdk", "-sdk", "--toolchain") else 1
            tokens = tokens[i:]
        else:
            break
    return tokens


def runs_device_suite(args, cwd):
    for index, arg in enumerate(args):
        value = arg.split("=", 1)[1] if arg.startswith(("--tags=", "-t=")) else None
        if arg in ("--tags", "-t") and index + 1 < len(args):
            value = args[index + 1]
        if value and re.search(r"\bintegration\b", value):
            return True
    paths = words(args)
    return any(DEVICE_SUITE_RE.search(p) for p in paths) or bool(DEVICE_SUITE_RE.search(cwd))


def reaches_device(tokens, cwd):
    path, args = tokens[0], tokens[1:]
    name = os.path.basename(path)
    if name in ALWAYS or name.startswith("idevice"):
        return not (name == "idevice_id" and args[:1] == ["-l"])
    if name in READ_ONLY:
        found = words(args, {"-s", "-t", "-H", "-P", "--set"} if name in ("adb", "simctl") else frozenset())
        first = found[0] if found else (args[0] if args else "help")
        if name == "simctl" and found[:2] == ["runtime", "list"]:
            return False
        return first not in READ_ONLY[name]
    if name == "flutter":
        found = words(args, FLUTTER_VALUE)
        sub = found[0] if found else ""
        if sub == "emulators":
            return any(a.startswith(("--launch", "--create")) for a in args)
        return sub in FLUTTER_DEVICE or (sub == "test" and runs_device_suite(args, cwd))
    if name in ("dart", "very_good"):
        found = words(args)
        if found[:1] == ["test"]:
            return runs_device_suite(args[1:], cwd)
        return any(re.match(r"patrol(_cli)?(:|$)", w) for w in found[:4])
    if name == "xcodebuild":
        return any(
            a in ("test", "test-without-building") and (i == 0 or args[i - 1] not in XCODEBUILD_VALUE)
            for i, a in enumerate(args)
        )
    if name == "open":
        return any(re.search(r"(^|/)(Simulator|DeviceHub)(\.app)?/?$", a) for a in args)
    if name == "websocat":
        return any(re.match(r"wss?://(127\.0\.0\.1|localhost|\[::1\]):\d+/(.+/)?ws$", a) for a in args)
    if name == "mise":
        found = words(args, {"-C", "--cd"})
        tasks = found[1:] if found[:1] in (["run"], ["r"]) else found[:1]
        picked = tasks[:1] + [tasks[i + 1] for i, t in enumerate(tasks[:-1]) if t == ":::"]
        return any(MISE_DEVICE_RE.match(t) and t not in MISE_SAFE for t in picked)
    if name in ("docker", "docker-compose"):
        found = words(args, COMPOSE_VALUE)
        if name == "docker" and found[:1] != ["compose"]:
            if found[:1] and found[0] in DOCKER_GROUPS:
                return found[1:2] != [] and found[1] in DOCKER_GROUP_CHANGES
            return bool(found) and found[0] in DOCKER_CHANGES
        sub = (found if name == "docker-compose" else found[1:])[:1]
        return bool(sub) and sub[0] not in COMPOSE_SAFE
    if name.endswith(".sh"):
        full = resolve(cwd, path)
        if name in SCRIPTS:
            return True
        if name == "agent_sim_test.sh":
            return "--make-template" in args
        return "/local_stack/" in full and not STACK_SAFE_RE.match(name)
    return False


def expand(token, variables):
    match = re.match(r"^\$\{?(\w+)\}?$", token)
    return tokenize(variables[match.group(1)]) if match and match.group(1) in variables else [token]


def find(cmd, cwd, depth=0):
    if depth > 5:
        return None
    cmd, nested = strip_heredocs(cmd.replace("\\\n", " "))
    nested += substitutions(cmd)
    variables = {}
    for segment in split_segments(cmd):
        tokens = tokenize(segment)
        for token in tokens:
            match = ASSIGN_RE.match(token)
            if not match:
                break
            variables[match.group(1)] = match.group(2)
        tokens = unwrap(tokens)
        if tokens:
            tokens = unwrap(expand(tokens[0], variables) + tokens[1:])
        if not tokens or not tokens[0]:
            continue
        # The closing parenthesis of a subshell is not part of the last word.
        tokens[-1] = tokens[-1].rstrip(")") or tokens[-1]
        name = os.path.basename(tokens[0])
        if name in ("cd", "pushd"):
            if len(tokens) > 1 and not tokens[1].startswith("-"):
                cwd = resolve(cwd, tokens[1])
            continue
        if name in SHELLS or tokens[0] in (".", "source"):
            args = tokens[1:]
            flags = [a for a in args if re.match(r"^-[a-z]+$", a)]
            if any("n" in f for f in flags):
                continue
            rest = words(args)
            if any("c" in f for f in flags):
                hit = find(rest[0], cwd, depth + 1) if rest else None
                if hit:
                    return hit
                continue
            if not rest:
                continue
            tokens = args[args.index(rest[0]):]
        elif name == "eval":
            hit = find(" ".join(tokens[1:]), cwd, depth + 1)
            if hit:
                return hit
            continue
        if reaches_device(tokens, cwd):
            return " ".join(tokens)[:160]
    for body in nested:
        hit = find(body, cwd, depth + 1)
        if hit:
            return hit
    return None


def main():
    start = os.environ.get("GUARD_CWD") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    print(find(sys.stdin.read(), start) or "", end="")


if __name__ == "__main__":
    main()
