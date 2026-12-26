#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# Compile Localizable.xcstrings into legacy .lproj/Localizable.strings files so
# SwiftPM can bundle them on Linux without Xcode's xcstringstool.
import json, os, sys

def esc(s):
    return (s.replace('\\', '\\\\').replace('"', '\\"')
             .replace('\n', '\\n').replace('\t', '\\t').replace('\r', '\\r'))

def main(xcstrings):
    base = os.path.dirname(os.path.abspath(xcstrings))
    d = json.load(open(xcstrings, encoding='utf-8'))
    strings = d.get('strings', {})
    langs = set()
    for v in strings.values():
        langs.update((v.get('localizations') or {}).keys())
    for lang in sorted(langs):
        out = os.path.join(base, lang + '.lproj')
        os.makedirs(out, exist_ok=True)
        with open(os.path.join(out, 'Localizable.strings'), 'w', encoding='utf-8') as f:
            for key, v in strings.items():
                loc = (v.get('localizations') or {}).get(lang) or {}
                val = loc.get('stringUnit', {}).get('value')
                if val is None:
                    val = key
                f.write('"%s" = "%s";\n' % (esc(key), esc(val)))
        print('wrote', lang, len(strings))

if __name__ == '__main__':
    main(sys.argv[1])
