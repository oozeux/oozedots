#!/usr/bin/env python3
import configparser
import glob
import os
import re
import sys

EXTENSIONS = ("svg", "png", "xpm")
PREFERRED_SIZE = 32
FALLBACK_THEMES = ("hicolor", "Adwaita", "breeze", "Papirus", "gnome", "oxygen")


def unique(items):
    seen = set()
    out = []
    for item in items:
        if item and item not in seen:
            seen.add(item)
            out.append(item)
    return out


def data_roots():
    home = os.path.expanduser("~")
    user = os.environ.get("USER", "")
    xdg_home = os.environ.get("XDG_DATA_HOME") or os.path.join(home, ".local", "share")
    xdg_dirs = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    roots = [xdg_home, os.path.join(home, ".nix-profile", "share")]
    roots += xdg_dirs
    roots += ["/run/current-system/sw/share", "/etc/profiles/per-user/%s/share" % user]
    return [r for r in unique(roots) if os.path.isdir(r)]


def configured_theme():
    home = os.path.expanduser("~")
    sources = (
        (os.path.join(home, ".config", "qt6ct", "qt6ct.conf"), "Appearance", "icon_theme"),
        (os.path.join(home, ".config", "gtk-3.0", "settings.ini"), "Settings", "gtk-icon-theme-name"),
        (os.path.join(home, ".config", "gtk-4.0", "settings.ini"), "Settings", "gtk-icon-theme-name"),
    )
    for path, section, key in sources:
        parser = configparser.RawConfigParser()
        try:
            parser.read(path, encoding="utf-8")
            value = parser.get(section, key).strip()
        except Exception:
            continue
        if value:
            return value
    return ""


def theme_dirs(roots, theme):
    return [os.path.join(r, "icons", theme) for r in roots if os.path.isdir(os.path.join(r, "icons", theme))]


def inherited(roots, theme, depth=0):
    if depth > 4:
        return []
    found = []
    for directory in theme_dirs(roots, theme):
        parser = configparser.RawConfigParser(strict=False)
        try:
            parser.read(os.path.join(directory, "index.theme"), encoding="utf-8")
            parents = parser.get("Icon Theme", "Inherits")
        except Exception:
            continue
        for parent in [p.strip() for p in parents.split(",") if p.strip()]:
            found.append(parent)
            found += inherited(roots, parent, depth + 1)
    return found


def theme_order(roots):
    first = configured_theme()
    order = []
    if first:
        order.append(first)
        order += inherited(roots, first)
    order += list(FALLBACK_THEMES)
    for root in roots:
        order += sorted(os.listdir(os.path.join(root, "icons"))) if os.path.isdir(os.path.join(root, "icons")) else []
    return unique(order)


def size_of(path):
    match = re.search(r"/(\d+)x\d+/", path) or re.search(r"/(\d+)/", path)
    return int(match.group(1)) if match else 0


def score(path):
    if path.endswith(".svg"):
        return (0, 0)
    size = size_of(path)
    if size >= PREFERRED_SIZE:
        return (1, size - PREFERRED_SIZE)
    return (2, PREFERRED_SIZE - size)


def search_theme(roots, theme, name):
    hits = []
    for directory in theme_dirs(roots, theme):
        for ext in EXTENSIONS:
            hits += glob.glob(os.path.join(directory, "*", "*", name + "." + ext))
            hits += glob.glob(os.path.join(directory, "*", name + "." + ext))
    return sorted(hits, key=score)


def lookup(name):
    if name.startswith("/"):
        return name if os.path.isfile(name) else ""
    roots = data_roots()
    for theme in theme_order(roots):
        hits = search_theme(roots, theme, name)
        if hits:
            return hits[0]
    for root in roots:
        for ext in EXTENSIONS:
            candidate = os.path.join(root, "pixmaps", name + "." + ext)
            if os.path.isfile(candidate):
                return candidate
    return ""


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(2)
    print(lookup(sys.argv[1]))
