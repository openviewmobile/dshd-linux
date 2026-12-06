#!/usr/bin/env bash
# Ensure the generated Debian package declares libasound2. Electron-builder's
# default Debian dependency list omits it, but the Electron runtime needs it.
set -euo pipefail
for deb in "$@"; do
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  dpkg-deb -R "$deb" "$tmp"
  python3 - "$tmp/DEBIAN/control" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
lines = p.read_text().splitlines()
out = []
found = False
for line in lines:
    if line.startswith('Depends:'):
        found = True
        deps = [d.strip() for d in line[len('Depends:'):].split(',') if d.strip()]
        if not any(d.startswith('libasound2') for d in deps):
            deps.insert(0, 'libasound2t64 | libasound2')
        line = 'Depends: ' + ', '.join(deps)
    out.append(line)
if not found:
    out.append('Depends: libasound2')
p.write_text('\n'.join(out) + '\n')
PY
  out="${deb}.tmp"
  dpkg-deb --build "$tmp" "$out" >/dev/null
  mv "$out" "$deb"
done
