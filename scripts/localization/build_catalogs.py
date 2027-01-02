#!/usr/bin/env python3
"""Rewrite the String Catalogs from the keys a build extracted.

Usage:
    xcodebuild build -scheme Stride -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath /tmp/runcheck-dd
    python3 scripts/localization/build_catalogs.py /tmp/runcheck-dd

The build writes one .stringsdata file per Swift file (SWIFT_EMIT_LOC_STRINGS).
This script collects the keys for the app and the widget extension, adds the
translations from the language modules here (ar.py, …) and writes
Stride/Resources/Localizable.xcstrings and RunCheckWidgets/Localizable.xcstrings.
It also writes Stride/Resources/AppShortcuts.xcstrings, the Siri phrases,
from the phrases in Stride/Intents/RunCheckIntents.swift (the build extracts
only the first phrase of each shortcut) and each language's SHORTCUT_PHRASES.
It exits non-zero and lists any key a language has no translation for.
"""

import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import ar  # noqa: E402

LANGUAGES = {"ar": ar}
CATALOGS = {
    "Stride.build": os.path.join(ROOT, "Stride/Resources/Localizable.xcstrings"),
    "RunCheckWidgets.build": os.path.join(ROOT, "RunCheckWidgets/Localizable.xcstrings"),
}
# Keys that are the same in every language and need no translation.
SKIP = {"", "🎉"}
# Siri phrases live in their own catalog, not in Localizable.
SHORTCUTS_TABLE = "AppShortcuts"
SHORTCUTS_SOURCE = os.path.join(ROOT, "Stride/Intents/RunCheckIntents.swift")
SHORTCUTS_CATALOG = os.path.join(ROOT, "Stride/Resources/AppShortcuts.xcstrings")


def extracted_keys(derived_data):
    keys = {target: {} for target in CATALOGS}
    pattern = os.path.join(derived_data, "Build/Intermediates.noindex/**/*.stringsdata")
    for path in glob.glob(pattern, recursive=True):
        # The innermost "<Target>.build" folder names the target.
        builds = [part for part in path.split(os.sep) if part.endswith(".build")]
        target = builds[-1] if builds else None
        if target not in CATALOGS:
            continue
        with open(path) as handle:
            data = json.load(handle)
        for table, entries in data.get("tables", {}).items():
            if table == SHORTCUTS_TABLE:
                continue
            for entry in entries:
                keys[target].setdefault(entry["key"], entry.get("comment"))
    return keys


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def plural(forms):
    return {"variations": {"plural": {form: unit(text) for form, text in forms.items()}}}


def substitution(spec, code):
    """A sentence with a plural count next to another value."""
    text, forms = spec[code]
    count = {"argNum": spec["argNum"], "formatSpecifier": "lld", **plural(forms)}
    return {**unit(text), "substitutions": {spec["name"]: count}}


def entry(key, comment):
    item = {}
    if comment:
        item["comment"] = comment
    localizations = {}
    for code, module in LANGUAGES.items():
        plurals = module.PLURALS.get(key)
        spec = module.SUBSTITUTIONS.get(key)
        if spec:
            localizations["en"] = substitution(spec, "en")
            localizations[code] = substitution(spec, code)
        elif plurals:
            localizations["en"] = plural(plurals["en"])
            localizations[code] = plural(plurals[code])
        elif key in module.AR:
            localizations[code] = unit(module.AR[key])
    if localizations:
        item["localizations"] = localizations
    return item


def shortcut_phrases():
    """Every phrase in the AppShortcutsProvider, spelled as the catalog keys them."""
    with open(SHORTCUTS_SOURCE) as handle:
        source = handle.read()
    phrases = []
    for block in re.findall(r"phrases: \[(.*?)\]", source, re.S):
        for literal in re.findall(r'"((?:[^"\\]|\\.)*)"', block):
            phrase = re.sub(r"\\\(\.applicationName\)", "${applicationName}", literal)
            phrase = re.sub(r"\\\(\\\.\$(\w+)\)", r"${\1}", phrase)
            phrases.append(phrase)
    return phrases


def write_shortcuts(missing):
    strings = {}
    for phrase in shortcut_phrases():
        localizations = {}
        for code, module in LANGUAGES.items():
            text = getattr(module, "SHORTCUT_PHRASES", {}).get(phrase)
            if text is None:
                missing.append(f"{code}: {phrase!r} (AppShortcuts)")
            else:
                localizations[code] = unit(text)
        strings[phrase] = {"localizations": localizations} if localizations else {}
    catalog = {"sourceLanguage": "en", "strings": strings, "version": "1.0"}
    with open(SHORTCUTS_CATALOG, "w") as handle:
        json.dump(catalog, handle, ensure_ascii=False, indent=2, sort_keys=True)
        handle.write("\n")
    print(f"{os.path.relpath(SHORTCUTS_CATALOG, ROOT)}: {len(strings)} phrases")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    keys = extracted_keys(sys.argv[1])
    missing = []
    for target, path in CATALOGS.items():
        strings = {}
        for key in sorted(keys[target]):
            if key in SKIP:
                strings[key] = {"shouldTranslate": False}
                continue
            for code, module in LANGUAGES.items():
                if not any(key in table for table in (module.AR, module.PLURALS, module.SUBSTITUTIONS)):
                    missing.append(f"{code}: {key!r} ({target})")
            strings[key] = entry(key, keys[target][key])
        catalog = {"sourceLanguage": "en", "strings": strings, "version": "1.0"}
        with open(path, "w") as handle:
            json.dump(catalog, handle, ensure_ascii=False, indent=2, sort_keys=True)
            handle.write("\n")
        print(f"{os.path.relpath(path, ROOT)}: {len(strings)} strings")
    write_shortcuts(missing)
    if missing:
        print("Missing translations:\n  " + "\n  ".join(missing))
        sys.exit(1)


if __name__ == "__main__":
    main()
