#!/usr/bin/env python3
import argparse
import os
import re
import subprocess

NIRI = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "niri")
BASE = os.path.join(NIRI, "config.base.kdl")
THEME = os.path.join(NIRI, "theme.kdl")
CONFIG = os.path.join(NIRI, "config.kdl")

ROUNDING_BLOCK = """
window-rule {{
    geometry-corner-radius {radius}
    clip-to-geometry true
}}
"""

def set_gaps(src, gaps):
    m = re.search(r"^layout\s*\{.*?^\}", src, re.M | re.S)
    if not m:
        return None
    block = m.group(0)
    if re.search(r"^\s*gaps\s+\d+", block, re.M):
        block2 = re.sub(r"^(\s*)gaps\s+\d+", lambda mm: f"{mm.group(1)}gaps {gaps}", block, count=1, flags=re.M)
    else:
        block2 = re.sub(r"^(layout\s*\{)", lambda mm: f"{mm.group(1)}\n    gaps {gaps}", block, count=1, flags=re.M)
    return src[:m.start()] + block2 + src[m.end():]

def set_radius(src, radius):
    if re.search(r"^\s*geometry-corner-radius\s+\d+", src, re.M):
        return re.sub(r"^(\s*)geometry-corner-radius\s+\d+",
                      lambda mm: f"{mm.group(1)}geometry-corner-radius {radius}", src, count=1, flags=re.M)
    return src + ROUNDING_BLOCK.format(radius=radius)

def block_span(text, name, start=0, end=None):
    end = len(text) if end is None else end
    for m in re.finditer(rf"^([ \t]*){re.escape(name)}\s*\{{", text[start:end], re.M):
        s = start + m.end()
        depth = 1
        i = s
        while i < len(text) and depth:
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
            i += 1
        return (s, i - 1)
    return None

def quote(value):
    if isinstance(value, str):
        return f'"{value}"'
    return str(value)

def body_indent(body):
    for line in body.split("\n"):
        if line.strip():
            return line[:len(line) - len(line.lstrip())]
    return "    "

def set_key(text, start, end, key, value, quoted=True):
    body = text[start:end]
    pattern = rf"^([ \t]*){re.escape(key)}\s+(?:\"[^\"]*\"|[^\s\}}]+)"
    rendered = quote(value) if quoted else str(value)
    if re.search(pattern, body, re.M):
        updated = re.sub(pattern, lambda mm: f"{mm.group(1)}{key} {rendered}",
                         body, count=1, flags=re.M)
    else:
        updated = f"\n{body_indent(body)}{key} {rendered}" + body
    return text[:start] + updated + text[end:]

def output_span(text, name):
    for m in re.finditer(r'^([ \t]*)output\s+(?:"([^"]*)"|([^\s{]+))\s*\{', text, re.M):
        if (m.group(2) or m.group(3)) != name:
            continue
        start = m.end()
        depth = 1
        i = start
        while i < len(text) and depth:
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
            i += 1
        return (start, i - 1)
    return None

def set_output(text, name, mode=None, scale=None, transform=None):
    span = output_span(text, name)
    keys = []
    if mode is not None:
        keys.append(("mode", mode, True))
    if scale is not None:
        keys.append(("scale", scale, False))
    if transform is not None:
        keys.append(("transform", transform, True))

    if span is None:
        body = ""
        for key, value, quoted in keys:
            body += f"    {key} {quote(value) if quoted else value}\n"
        return text.rstrip("\n") + f'\n\noutput "{name}" {{\n{body}}}\n'

    result = text
    for key, value, quoted in keys:
        found = output_span(result, name)
        result = set_key(result, found[0], found[1], key, value, quoted)
    return result

def set_input(text, key, value):
    path = ["input"]
    if key in ("layout", "variant", "options"):
        path += ["keyboard", "xkb"]
    else:
        path += ["keyboard"]
    span = (0, len(text))
    for name in path:
        found = block_span(text, name, *span)
        if not found:
            indent = "    " * len(path[:path.index(name)])
            open_block = f"\n{indent}{name} {{\n{indent}    {key} {quote(value)}\n{indent}}}"
            at = span[1]
            return text[:at] + open_block + text[at:]
        span = found
    return set_key(text, span[0], span[1], key, value)

def read(path):
    with open(path, "r", encoding="utf-8") as fh:
        return fh.read()

def write(path, text):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--gaps", type=int)
    ap.add_argument("--radius", type=int)
    ap.add_argument("--kb-layout")
    ap.add_argument("--kb-variant")
    ap.add_argument("--kb-options")
    ap.add_argument("--repeat-delay", type=int)
    ap.add_argument("--repeat-rate", type=int)
    ap.add_argument("--output")
    ap.add_argument("--output-mode")
    ap.add_argument("--output-scale", type=float)
    ap.add_argument("--output-transform")
    ap.add_argument("--reload", action="store_true")
    args = ap.parse_args()

    split = os.path.exists(BASE)
    target = BASE if split else CONFIG
    if not os.path.exists(target):
        raise SystemExit(f"niri-config: no encuentro {target}")

    text = read(target)

    if args.gaps is not None:
        updated = set_gaps(text, args.gaps)
        if updated is not None:
            text = updated
        elif split and os.path.exists(THEME):
            theme_src = read(THEME)
            updated = set_gaps(theme_src, args.gaps)
            if updated is not None:
                write(THEME, updated)
        else:
            text += f"\nlayout {{\n    gaps {args.gaps}\n}}\n"

    if args.radius is not None:
        text = set_radius(text, args.radius)

    if args.kb_layout is not None:
        text = set_input(text, "layout", args.kb_layout)
    if args.kb_variant is not None:
        text = set_input(text, "variant", args.kb_variant)
    if args.kb_options is not None:
        text = set_input(text, "options", args.kb_options)
    if args.repeat_delay is not None:
        text = set_input(text, "repeat-delay", args.repeat_delay)
    if args.repeat_rate is not None:
        text = set_input(text, "repeat-rate", args.repeat_rate)

    if args.output is not None:
        text = set_output(text, args.output, args.output_mode, args.output_scale, args.output_transform)

    write(target, text)

    if split:
        theme = read(THEME) if os.path.exists(THEME) else ""
        if args.radius is not None and theme:
            theme = set_radius(theme, args.radius)
            write(THEME, theme)
        write(CONFIG, text + theme)

    if args.reload:
        subprocess.run(["niri", "msg", "action", "load-config-file"], check=False)

    if args.kb_layout is not None:
        print(f"layout={args.kb_layout}")
    if args.repeat_delay is not None or args.repeat_rate is not None:
        print(f"repeat={args.repeat_delay}/{args.repeat_rate}")
    if args.output is not None:
        print(f"output={args.output} {args.output_mode or ''} {args.output_scale or ''} {args.output_transform or ''}".strip())

if __name__ == "__main__":
    main()
