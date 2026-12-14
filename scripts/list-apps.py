#!/usr/bin/env python3
import json
import os
import sys

def app_dirs():
    home = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    dirs = [home]
    extra = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    dirs.extend([d for d in extra.split(":") if d])
    dirs.extend([
        os.path.expanduser("~/.local/share/flatpak/exports/share"),
        "/var/lib/flatpak/exports/share",
    ])
    out = []
    for d in dirs:
        path = os.path.join(d, "applications")
        if path not in out:
            out.append(path)
    return out

def parse(path):
    entry = {}
    in_main = False
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            for raw in fh:
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("[") and line.endswith("]"):
                    in_main = line == "[Desktop Entry]"
                    continue
                if not in_main or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                if key.endswith("[es]"):
                    key = key[:-4]
                elif key in entry:
                    continue
                entry[key] = value
    except OSError:
        return None
    return entry

def main():
    seen = set()
    apps = []
    for directory in app_dirs():
        if not os.path.isdir(directory):
            continue
        for name in sorted(os.listdir(directory)):
            if not name.endswith(".desktop"):
                continue
            app_id = name[:-8]
            if app_id in seen:
                continue
            entry = parse(os.path.join(directory, name))
            if not entry:
                continue
            if entry.get("NoDisplay", "").lower() == "true":
                continue
            if entry.get("Hidden", "").lower() == "true":
                continue
            app_name = entry.get("Name")
            if not app_name:
                continue
            seen.add(app_id)
            apps.append({
                "id": app_id,
                "name": app_name,
                "icon": entry.get("Icon", ""),
                "comment": entry.get("Comment", ""),
                "terminal": entry.get("Terminal", "").lower() == "true",
                "categories": entry.get("Categories", ""),
            })
    apps.sort(key=lambda a: a["name"].lower())
    json.dump(apps, sys.stdout, ensure_ascii=False)

if __name__ == "__main__":
    main()
