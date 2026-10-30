"""Bootstrap the Linux x86_64 C++ language service over an existing SSH login."""

import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
REMOTE_PROGRAM = r'''
from pathlib import Path
import datetime
import hashlib
import platform
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile

assert platform.system() == 'Linux' and platform.machine() == 'x86_64', 'Requires Linux x86_64'
home = Path.home()
base = home / '.local/share/clangd'
binary = base / 'clangd_23.1.0/bin/clangd'
if not binary.exists():
    base.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='download-', dir=base) as scratch:
        scratch = Path(scratch)
        archive = scratch / 'clangd.zip'
        url = 'https://github.com/clangd/clangd/releases/download/23.1.0/clangd-linux-23.1.0.zip'
        print('Downloading official clangd 23.1.0', flush=True)
        with urllib.request.urlopen(url, timeout=60) as response, archive.open('wb') as output:
            shutil.copyfileobj(response, output)
        expected = 'e53b1a96196095faedb7642cf64964f7fb9ad4a0c1f00dd2c172a3d9dcbafdfd'
        assert hashlib.sha256(archive.read_bytes()).hexdigest() == expected, 'Archive checksum differs'
        with zipfile.ZipFile(archive) as package:
            assert all(not Path(p.filename).is_absolute() and '..' not in Path(p.filename).parts for p in package.infolist())
            package.extractall(scratch)
        (scratch / 'clangd_23.1.0').rename(base / 'clangd_23.1.0')
        binary.chmod(0o755)
print(subprocess.run([str(binary), '--version'], capture_output=True, text=True, check=True).stdout.splitlines()[0])
clangd_config = home / '.config/clangd/config.yaml'
if not clangd_config.exists():
    clangd_config.parent.mkdir(parents=True, exist_ok=True)
    clangd_config.write_text(payload['clangd_config'])
settings_path = home / '.vscode-server/data/Machine/settings.json'
settings = json.loads(settings_path.read_text()) if settings_path.exists() else {}
merged = {**settings, **payload['settings']}
# Clang can select a newer GCC runtime whose C++ headers are not installed.
# For standalone files, use the toolchain of the actual g++ used by Space l r.
gxx = shutil.which('g++')
fallback = merged.get('clangd.fallbackFlags', [])
if gxx and not any(flag.startswith(('--gcc-install-dir', '--gcc-toolchain', '--sysroot', '-isysroot')) for flag in fallback):
    result = subprocess.run([gxx, '-print-libgcc-file-name'], capture_output=True, text=True, check=True)
    libgcc = Path(result.stdout.strip())
    if libgcc.is_absolute() and libgcc.is_file():
        merged['clangd.fallbackFlags'] = [*fallback, '--gcc-install-dir=' + str(libgcc.parent)]
if merged != settings:
    settings_path.parent.mkdir(parents=True, exist_ok=True)
    if settings_path.exists():
        stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
        shutil.copy2(settings_path, settings_path.with_name('settings.before-dotfiles-clangd-' + stamp + '.json'))
    settings_path.write_text(json.dumps(merged, indent=2) + '\n')
print('Remote C++ settings ready:', settings_path)
'''


def main():
    if len(sys.argv) != 2 or sys.argv[1].startswith('-'):
        raise SystemExit('Usage: python3 vscode/setup-remote.py user@host')
    payload = {
        'settings': json.loads((ROOT / 'remote-settings.json').read_text()),
        'clangd_config': (ROOT.parent / 'config/clangd/config.yaml').read_text(),
    }
    program = 'import json\npayload = json.loads(' + repr(json.dumps(payload)) + ')\n' + REMOTE_PROGRAM
    subprocess.run(
        ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10', sys.argv[1], 'python3', '-u', '-'],
        input=program, text=True, check=True,
    )


if __name__ == '__main__':
    main()
