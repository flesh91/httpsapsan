#!/usr/bin/env python3
"""Collects the licences of the third-party code HttpSapsan ships (not the Flutter/Dart
packages: Flutter adds those to the app by itself) into app/assets/licenses (read by the app's
licence page) and THIRD_PARTY_NOTICES.md. Covered: the bundled fonts and every Rust crate of the
core. Run it after changing dependencies.
"""
import json, os, subprocess, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
blocks = collections.OrderedDict()  # licence text -> [package names]

def add(name, text, to=blocks):
    text = text.strip('\n')
    if text:
        to.setdefault(text, []).append(name)

def read(path):
    with open(path, encoding='utf-8', errors='replace') as f:
        return f.read()

for family, file in (('Commissioner (font)', 'Commissioner-OFL.txt'), ('JetBrains Mono (font)', 'JetBrainsMono-OFL.txt')):
    add(family, read(os.path.join(ROOT, 'app', 'assets', 'licenses', file)))

meta = json.loads(subprocess.check_output(
    ['cargo', 'metadata', '--format-version', '1'], cwd=os.path.join(ROOT, 'core')))
workspace = set(meta['workspace_members'])
for p in sorted(meta['packages'], key=lambda p: p['name']):
    if p['id'] in workspace:
        continue
    d = os.path.dirname(p['manifest_path'])
    files = sorted(f for f in os.listdir(d) if f.upper().startswith(('LICENSE', 'LICENCE', 'COPYING', 'NOTICE')))
    name = f"{p['name']} {p['version']}"
    if files:
        for f in files:
            if os.path.isfile(os.path.join(d, f)):
                add(name, read(os.path.join(d, f)))
    else:
        add(name, f"Licence: {p.get('license') or 'see the crate'} (no licence file in the crate).")

def app(part, path):
    os.makedirs(path, exist_ok=True)
    with open(os.path.join(path, 'third_party.txt'), 'w', encoding='utf-8') as f:
        for text, names in part.items():
            f.write('PACKAGES: ' + ', '.join(sorted(set(names))) + '\n---\n' + text + '\n=====\n')

def notices(path, entries, more=''):
    with open(path, 'w', encoding='utf-8') as f:
        f.write(f'# Third-party notices\n\nHttpSapsan includes the following third-party software{more}. '
                'Flutter and Dart packages are listed in the app (Settings → Third-party licences).\n\n')
        for text, names in entries:
            f.write('## ' + ', '.join(sorted(set(names))) + '\n\n```\n' + text + '\n```\n\n')

entries = list(blocks.items())
out_dir = os.path.join(ROOT, 'app', 'assets', 'licenses')
app(blocks, out_dir)
notices(os.path.join(ROOT, 'THIRD_PARTY_NOTICES.md'), entries)
print(f'{sum(len(v) for _, v in entries)} entries, {len(entries)} distinct licence texts')
