#!/usr/bin/env python3
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

CONFIG_DIR = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "niri")

SHELL_LABELS = {
    "launcher toggle": "Launcher",
    "dashboard toggle": "Dashboard",
    "sidebar toggle": "Notifications",
    "nexus toggle": "Nexus",
    "lock toggle": "Lock screen",
    "session toggle": "Session menu",
}

def fail(message):
    json.dump({"ok": False, "error": message}, sys.stdout)
    sys.stdout.write("\n")
    sys.exit(1)

def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()

def unquote(line):
    out = []
    quoted = False
    escaped = False
    for ch in line:
        if quoted:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == '"':
                quoted = False
                out.append('"')
            continue
        if ch == '"':
            quoted = True
            out.append('"')
            continue
        out.append(ch)
    return "".join(out)

def code(line):
    return unquote(line).split("//")[0]

def binds_span(lines):
    start = None
    depth = 0
    for i, line in enumerate(lines):
        stripped = code(line)
        if start is None:
            if depth == 0 and re.match(r"\s*binds\s*\{", stripped):
                start = i
                depth = stripped.count("{") - stripped.count("}")
                if depth <= 0:
                    return start, i
                continue
            depth += stripped.count("{") - stripped.count("}")
            continue
        depth += stripped.count("{") - stripped.count("}")
        if depth <= 0:
            return start, i
    return None, None

def entries(lines, start, end):
    found = []
    current = None
    for i in range(start + 1, end):
        stripped = code(lines[i])
        if current is None:
            if not stripped.strip():
                continue
            current = {"start": i, "end": i, "depth": 0}
        current["depth"] += stripped.count("{") - stripped.count("}")
        if current["depth"] <= 0:
            current["end"] = i
            found.append(current)
            current = None
    return found

def key_of(line):
    match = re.match(r"\s*([^\s{]+)", line)
    return match.group(1) if match else ""

def describe(index, text, keys):
    body = text[text.find("{") + 1:text.rfind("}")] if "{" in text else text
    launch = re.search(r'spawn-sh\s+"(.*?)"', body)
    if launch:
        command = launch.group(1)
        match = re.match(r"qs -c \S+ ipc call (\w+) (\w+)", command)
        if match:
            action = f"{match.group(1)} {match.group(2)}"
            label = SHELL_LABELS.get(action, action.replace("-", " ").capitalize())
            return {"index": index, "keys": keys, "kind": "shell", "command": command,
                    "action": action, "label": label, "detail": command}
        words = command.split()
        label = os.path.basename(words[0]) if words else "Shell command"
        plain = [word for word in words[1:] if not word.startswith("-")]
        if label.endswith(".sh") and plain:
            label = plain[-1].replace("-", " ").capitalize()
        elif label.endswith(".sh"):
            label = label[:-3].replace("-", " ").replace("_", " ").capitalize()
        elif plain:
            label = f"{label} {plain[0]}"
        return {"index": index, "keys": keys, "kind": "shell", "command": command,
                "action": "", "label": label, "detail": command}
    spawn = re.search(r'spawn\s+"([^"]*)"(?:\s+"([^"]*)")?', body)
    if spawn:
        program = spawn.group(1)
        argument = spawn.group(2) or ""
        desktop = argument if program == "gtk-launch" else ""
        label = argument if program == "gtk-launch" and argument else os.path.basename(program)
        return {"index": index, "keys": keys, "kind": "app", "command": (program + " " + argument).strip(),
                "desktop": desktop, "action": "", "label": label}
    action = re.search(r"([a-z][a-z0-9-]+)", body)
    name = action.group(1) if action else body.strip().split(";")[0].strip()
    return {"index": index, "keys": keys, "kind": "niri", "command": "", "action": name,
            "label": name.replace("-", " ").replace("_", " ").capitalize()}

def load(path):
    text = read(path)
    lines = text.splitlines(True)
    start, end = binds_span(lines)
    if start is None:
        fail(f"no binds block found in {path}")
    found = entries(lines, start, end)
    return text, lines, start, end, found

def merge_fragments(found, lines):
    out = []
    for i, entry in enumerate(found):
        text = "".join(lines[entry["start"]:entry["end"] + 1])
        keys = key_of(lines[entry["start"]])
        out.append(describe(i, text, keys))
    return out

def make_entry(keys, kind, value, indent):
    if kind == "app":
        return f'{indent}{keys} {{ spawn "gtk-launch" "{value}"; }}\n'
    if kind == "shell":
        escaped = value.replace("\\", "\\\\").replace('"', '\\"')
        return f'{indent}{keys} {{ spawn-sh "{escaped}"; }}\n'
    return f"{indent}{keys} {{ {value}; }}\n"

def replace_key(line, keys):
    match = re.match(r"(\s*)([^\s{]+)(.*)", line, re.S)
    if not match:
        return line
    return f"{match.group(1)}{keys}{match.group(3)}"

def validate(text, split, theme_path):
    full = text + (read(theme_path) if split and os.path.exists(theme_path) else "")
    handle = tempfile.NamedTemporaryFile("w", suffix=".kdl", delete=False)
    try:
        handle.write(full)
        handle.close()
        result = subprocess.run(["niri", "validate", "-c", handle.name], capture_output=True, text=True)
    finally:
        os.unlink(handle.name)
    if result.returncode != 0:
        message = re.sub(r"\x1b\[[0-9;]*m", "", result.stderr or result.stdout)
        leaf = [line.split("\u2570\u2500\u25b6", 1)[1].strip() for line in message.splitlines() if "\u2570\u2500\u25b6" in line]
        fail(leaf[-1] if leaf else "niri rejected the resulting config")

def commit(text, base_path, config_path, split, theme_path, reload):
    validate(text, split, theme_path)
    backup = base_path + ".bak"
    shutil.copyfile(base_path, backup)
    with open(base_path, "w", encoding="utf-8") as fh:
        fh.write(text)
    if split:
        theme = read(theme_path) if os.path.exists(theme_path) else ""
        with open(config_path, "w", encoding="utf-8") as fh:
            fh.write(text + theme)
    if reload:
        subprocess.run(["niri", "msg", "action", "load-config-file"], capture_output=True)

def check_duplicate(lines, start, end, keys, skip):
    for index, entry in enumerate(entries(lines, start, end)):
        if index == skip:
            continue
        existing = key_of(lines[entry["start"]])
        if existing.lower() == keys.lower():
            fail(f"{keys} is already bound to {describe(index, ''.join(lines[entry['start']:entry['end'] + 1]), existing)['label']}")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["list", "add", "set-key", "remove"])
    parser.add_argument("--dir", default=CONFIG_DIR)
    parser.add_argument("--keys")
    parser.add_argument("--app")
    parser.add_argument("--shell")
    parser.add_argument("--niri-action", dest="niri_action")
    parser.add_argument("--index", type=int)
    parser.add_argument("--no-reload", action="store_true")
    args = parser.parse_args()

    base_path = os.path.join(args.dir, "config.base.kdl")
    config_path = os.path.join(args.dir, "config.kdl")
    theme_path = os.path.join(args.dir, "theme.kdl")
    split = os.path.exists(base_path)
    target = base_path if split else config_path
    if not os.path.exists(target):
        fail(f"no niri config found in {args.dir}")

    text, lines, start, end, found = load(target)

    if args.action == "list":
        json.dump({"ok": True, "config": target, "split": split, "binds": merge_fragments(found, lines)},
                  sys.stdout, ensure_ascii=False)
        sys.stdout.write("\n")
        return

    keys = (args.keys or "").strip()
    if args.action in ("add", "set-key"):
        if not keys:
            fail("a key combination is required")
        if " " in keys:
            fail(f"invalid key combination: {keys}")

    if args.action == "add":
        check_duplicate(lines, start, end, keys, -1)
        indent = "    "
        if found:
            first = lines[found[0]["start"]]
            indent = first[:len(first) - len(first.lstrip())] or indent
        closing = lines[end]
        closing_indent = closing[:len(closing) - len(closing.lstrip())]
        if args.app:
            entry = make_entry(keys, "app", args.app, indent)
        elif args.shell:
            entry = make_entry(keys, "shell", args.shell, indent)
        elif args.niri_action:
            entry = make_entry(keys, "niri", args.niri_action, indent)
        else:
            fail("nothing to bind: pass --app, --shell or --niri-action")
        insertion = entry
        if not insertion.endswith("\n"):
            insertion += "\n"
        lines.insert(end, insertion)
        if not closing.endswith("\n"):
            lines[end + 1] = closing + "\n"
        commit("".join(lines), base_path, config_path, split, theme_path, not args.no_reload)
        json.dump({"ok": True, "keys": keys, "indent": closing_indent}, sys.stdout)
        sys.stdout.write("\n")
        return

    if args.index is None or args.index < 0 or args.index >= len(found):
        fail("invalid binding index")

    entry = found[args.index]

    if args.action == "set-key":
        check_duplicate(lines, start, end, keys, args.index)
        lines[entry["start"]] = replace_key(lines[entry["start"]], keys)
        commit("".join(lines), base_path, config_path, split, theme_path, not args.no_reload)
        json.dump({"ok": True, "keys": keys}, sys.stdout)
        sys.stdout.write("\n")
        return

    del lines[entry["start"]:entry["end"] + 1]
    commit("".join(lines), base_path, config_path, split, theme_path, not args.no_reload)
    json.dump({"ok": True, "removed": args.index}, sys.stdout)
    sys.stdout.write("\n")

if __name__ == "__main__":
    main()
