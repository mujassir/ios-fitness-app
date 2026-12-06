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
It exits non-zero and lists any key a language has no translation for.
"""

import glob
import json
import os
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
        for entries in data.get("tables", {}).values():
            for entry in entries:
                keys[target].setdefault(entry["key"], entry.get("comment"))
    return keys


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def plural(forms):
    return {"variations": {"plural": {form: unit(text) for form, text in forms.items()}}}


def entry(key, comment):
    item = {}
    if comment:
        item["comment"] = comment
    localizations = {}
    for code, module in LANGUAGES.items():
        plurals = module.PLURALS.get(key)
        if plurals:
            localizations["en"] = plural(plurals["en"])
            localizations[code] = plural(plurals[code])
        elif key in module.AR:
            localizations[code] = unit(module.AR[key])
    if localizations:
        item["localizations"] = localizations
    return item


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
                if key not in module.AR and key not in module.PLURALS:
                    missing.append(f"{code}: {key!r} ({target})")
            strings[key] = entry(key, keys[target][key])
        catalog = {"sourceLanguage": "en", "strings": strings, "version": "1.0"}
        with open(path, "w") as handle:
            json.dump(catalog, handle, ensure_ascii=False, indent=2, sort_keys=True)
            handle.write("\n")
        print(f"{os.path.relpath(path, ROOT)}: {len(strings)} strings")
    if missing:
        print("Missing translations:\n  " + "\n  ".join(missing))
        sys.exit(1)


if __name__ == "__main__":
    main()
