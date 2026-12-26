#!/usr/bin/env python3
"""Name the first command in a shell string that reaches a device, a running
app or the shared local stack. Prints it, or nothing.

The rule is .claude/skills/validate-issue/flutter-lens.md §0. Only a word in
command position counts, so `grep "flutter run"` and a heredoc written to a
file stay allowed. This stops accidents; it is not a sandbox: scripts are
judged by name and never opened.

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
INTERPRETERS = {"python", "python3", "node", "ruby"}
ASSIGN_RE = re.compile(r"^([A-Za-z_]\w*)=(.*)$", re.S)
# NAME=$(mise which flutter)
LOOKUP_RE = re.compile(r"""^\s*(?:export\s+)?(\w+)="?\$\((?:mise\s+which|which|command\s+-v)\s+([\w.-]+)""")
QUOTED = r"""'[^']*'|"(?:\\.|[^"\\])*"|\\."""
WORD = rf"""(?:{QUOTED}|\$\([^)]*\)|[^\s'"\\;|&<>()])+"""
HEREDOC_RE = re.compile(rf"(?<!<)<<(-?)[ \t]*({WORD})")
# A redirection and its target. It may stand anywhere among a command's words,
# and its & or | does not end the command.
REDIRECTION = rf"(?:&>>?|<<<|<<-?|<>|<&|>>|>&|>\||[<>])[ \t]*(?:{WORD})?"
REDIRECTION_RE = re.compile(REDIRECTION, re.S)
# With its file descriptor. Quoted text is matched first, to be kept.
DROPPED_RE = re.compile(rf"({QUOTED})|(?:(?<![^\s(])\d+)?{REDIRECTION}", re.S)
DEVICE_SUITE_RE = re.compile(r"(^|/)(integration_test\w*|test/manual)(/|$)")
SUITE_NAME_RE = re.compile(r"(^|[\s/=(<])(integration_test\w*|test/manual)([\s/)*]|$)")
HIDDEN_PATH_RE = re.compile(r"[$`]|\{\}")
FLUTTER_DEVICE = {"run", "drive", "install", "attach", "logs", "screenshot"}
FLUTTER_VALUE = {"-d", "--device-id"}
ALWAYS = {"scrcpy", "ios-deploy", "cfgutil", "iproxy", "idb", "idb_companion"}
# Tools whose harmless uses are few enough to list; any other use is refused.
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
GRADLE_DEVICE_RE = re.compile(r"(un)?install[A-Z]|connected[A-Z]")
FASTLANE_DEVICE = {"capture", "screenshots", "snapshot"}
XCODEBUILD_VALUE = {"-scheme", "-target", "-configuration", "-workspace", "-project"}
MISE_SAFE = {"local_status", "local_build"}
MISE_DEVICE_RE = re.compile(r"^(e2e_test|emulator\w*|local_\w+|test_local_name_server)$")
SCRIPTS = {
    "flutter-machine.sh", "sim_up.sh", "run_dev.sh", "ui_smoke_ios.sh",
    "run_comprehensive_camera_tests.sh", "clear_cache.sh",
}
SCRIPT_RE = re.compile(r"\.(sh|py|m?js|rb)$")
STACK_SAFE_RE = re.compile(r"^((test_\w+_scripts|preflight|android_sdk)\.sh|merge_logs\.py)$")
COMPOSE_SAFE = {"ps", "logs", "config", "images", "top", "ls", "version", "port", "build", "pull"}
COMPOSE_VALUE = {
    "-f", "--file", "-p", "--project-name", "--env-file", "--profile", "--project-directory",
    "--context", "-H", "--host",
}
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
        redirection = REDIRECTION_RE.match(cmd, i)
        if redirection:
            i = redirection.end()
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


def drop_redirections(segment):
    return DROPPED_RE.sub(lambda match: match.group(1) or "", segment)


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


def shell_call(args):
    """A shell's option letters, and the words after its options."""
    letters, i = "", 0
    while i < len(args) and re.match(r"[-+]\w|--\w", args[i]):
        if args[i].startswith("--"):
            i += 2 if args[i] in ("--rcfile", "--init-file") else 1
            continue
        letters += args[i][1:] if args[i][0] == "-" else ""
        i += 2 if args[i][-1] in "oO" else 1  # `-euo pipefail`
    return letters, args[i:]


def reads_commands(line):
    """Whether the last command on a line is a shell that runs its input."""
    segments = split_segments(line)
    tokens = unwrap(tokenize(drop_redirections(segments[-1]))) if segments else []
    if not tokens or os.path.basename(tokens[0]) not in SHELLS:
        return False
    letters, rest = shell_call(tokens[1:])
    return "c" not in letters and ("s" in letters or not rest)


def strip_heredocs(cmd):
    """Drop heredoc bodies; return those that a shell runs."""
    lines, kept, fed, i = cmd.split("\n"), [], [], 0
    while i < len(lines):
        line = rest = lines[i]
        i += 1
        for match in HEREDOC_RE.finditer(line):
            delimiter = tokenize(match.group(2))[0]
            end = next((j for j in range(i, len(lines)) if (
                lines[j].lstrip("\t") if match.group(1) else lines[j]).rstrip() == delimiter), None)
            if end is None:
                continue  # `1 << 4`, or quoted text
            if reads_commands(line[:match.start()]) or reads_commands(line[match.end():]):
                fed.append("\n".join(lines[i:end]))
            rest = rest.replace(match.group(0), "", 1)
            i = end + 1
        kept.append(rest)
    return "\n".join(kept), fed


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
        elif head == "command" and tokens[1:2] in (["-v"], ["-V"]):
            return []  # a lookup
        elif head == "bundle" and tokens[1:2] == ["exec"]:
            tokens = tokens[2:]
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


def names_device_suite(segment):
    """Whether a segment may hand a device suite to a later `flutter test`."""
    tokens = unwrap(tokenize(drop_redirections(segment)))
    name, args = os.path.basename(tokens[0]) if tokens else "", tokens[1:]
    if name in ("flutter", "dart") and words(args)[:1] in (["analyze"], ["format"]):
        return False
    if name in ("grep", "rg") and any(re.match(r"-\w*v|--invert-match$", a) for a in args):
        return False
    # A git pathspec such as `:!integration_test` excludes.
    return any(SUITE_NAME_RE.search(t) for t in tokenize(segment) if not t.startswith(":"))


def runs_device_suite(args, cwd):
    for index, arg in enumerate(args):
        value = arg.split("=", 1)[1] if arg.startswith(("--tags=", "-t=")) else None
        if arg in ("--tags", "-t") and index + 1 < len(args):
            value = args[index + 1]
        if value and re.search(r"\bintegration\b", value):
            return True
    paths = words(args)
    return any(DEVICE_SUITE_RE.search(p) for p in paths) or bool(DEVICE_SUITE_RE.search(cwd))


def runs_stack_script(path, cwd):
    name = os.path.basename(path)
    return bool(SCRIPT_RE.search(name)) and "/local_stack/" in resolve(cwd, path) and not STACK_SAFE_RE.match(name)


def reaches_device(tokens, cwd, hidden_suite):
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
        return sub in FLUTTER_DEVICE or (sub == "test" and (hidden_suite or runs_device_suite(args, cwd)))
    if name in ("dart", "very_good"):
        found = words(args)
        if found[:1] == ["test"]:
            return hidden_suite or runs_device_suite(args[1:], cwd)
        return any(re.match(r"patrol(_cli)?(:|$)", w) for w in found[:4])
    if name == "xcodebuild":
        return any(
            a in ("test", "test-without-building") and (i == 0 or args[i - 1] not in XCODEBUILD_VALUE)
            for i, a in enumerate(args)
        )
    if name == "open":
        return any(re.search(r"(^|/)(Simulator|DeviceHub)(\.app)?/?$|^com\.apple\.iphonesimulator$", a) for a in args)
    if name in ("gradle", "gradlew"):
        return any(GRADLE_DEVICE_RE.match(a.rsplit(":", 1)[-1]) for a in args)
    if name == "fastlane":
        return not FASTLANE_DEVICE.isdisjoint(args)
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
    if name in INTERPRETERS:
        return any(runs_stack_script(p, cwd) for p in words(args)[:1])
    if name == "agent_sim_test.sh":
        return "--make-template" in args
    return name in SCRIPTS or runs_stack_script(path, cwd)


def expand(token, variables):
    match = re.match(r"^\$\{?(\w+)\}?$", token)
    return tokenize(variables[match.group(1)]) if match and match.group(1) in variables else [token]


def find(cmd, cwd, named=False, depth=0):
    """`named`: a device suite is named somewhere around this command."""
    if depth > 5:
        return None
    cmd, nested = strip_heredocs(cmd.replace("\\\n", " "))
    nested += substitutions(cmd)
    variables, segments = {}, split_segments(cmd)
    named = named or any(names_device_suite(s) for s in segments)
    for segment in segments:
        tokens = tokenize(drop_redirections(segment))
        for token in tokens:
            match = ASSIGN_RE.match(token)
            if not match:
                break
            variables[match.group(1)] = match.group(2)
        lookup = LOOKUP_RE.match(segment)
        if lookup:
            variables[lookup.group(1)] = lookup.group(2)
        piped = any(os.path.basename(t) == "xargs" for t in tokens)
        tokens = unwrap(tokens)
        if tokens:
            tokens = unwrap(expand(tokens[0], variables) + tokens[1:])
        if tokens and os.path.basename(tokens[0]) == "find":
            at = next((i for i, t in enumerate(tokens) if t in ("-exec", "-execdir", "-ok", "-okdir")), len(tokens))
            tokens = unwrap(tokens[at + 1:])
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
            letters, tokens = shell_call(tokens[1:])
            if "n" in letters or not tokens:
                continue
            if "c" in letters:
                hit = find(tokens[0], cwd, named, depth + 1)
                if hit:
                    return hit
                continue
        elif name == "eval":
            hit = find(" ".join(tokens[1:]), cwd, named, depth + 1)
            if hit:
                return hit
            continue
        hidden = piped or any(HIDDEN_PATH_RE.search(t) for t in tokens[1:])
        if reaches_device(tokens, cwd, named and hidden):
            return " ".join(tokens)[:160]
    for body in nested:
        hit = find(body, cwd, named, depth + 1)
        if hit:
            return hit
    return None


def main():
    start = os.environ.get("GUARD_CWD") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
    print(find(sys.stdin.read(), start) or "", end="")


if __name__ == "__main__":
    main()
