#!/usr/bin/env python3
"""Install the exact Godot editor and templates for a hosted CI build."""

import hashlib
from http.client import IncompleteRead
import os
from pathlib import Path
import platform
import subprocess
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen
import zipfile

from package_release import GODOT_VERSION


VERSION = GODOT_VERSION.removesuffix(".stable") + "-stable"
DOWNLOAD_URL = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}"


def download_checked(asset, folder, checksums):
    expected = checksums[asset]
    path = folder / asset
    for attempt in range(3):
        digest = hashlib.sha512()
        try:
            with urlopen(f"{DOWNLOAD_URL}/{asset}", timeout=60) as response, path.open("wb") as destination:
                while chunk := response.read(1024 * 1024):
                    digest.update(chunk)
                    destination.write(chunk)
            break
        except (URLError, TimeoutError, ConnectionError, IncompleteRead) as exc:
            if attempt == 2 or (isinstance(exc, HTTPError) and exc.code not in {408, 429, 500, 502, 503, 504}):
                raise
            print(f"Retrying {asset} after {type(exc).__name__}", flush=True)
            time.sleep(2 ** (attempt + 1))
    if digest.hexdigest() != expected:
        raise ValueError(f"SHA-512 mismatch for {asset}")
    return path


def main():
    folder = Path(os.environ["RUNNER_TEMP"]) / f"godot-{VERSION}"
    folder.mkdir()
    checksums = {}
    for line in Path(__file__).with_name("checksums.txt").read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#"):
            checksum, name = line.split(maxsplit=1)
            checksums[name.lstrip("*")] = checksum.lower()

    host = platform.system()
    if host == "Windows":
        name = f"Godot_v{VERSION}_win64.exe"
        command = f"Godot_v{VERSION}_win64_console.exe"
    elif host == "Linux":
        name = f"Godot_v{VERSION}_linux.x86_64"
        command = name
    elif host == "Darwin":
        name = f"Godot_v{VERSION}_macos.universal"
        command = "Godot.app/Contents/MacOS/Godot"
    else:
        raise ValueError(f"Unsupported CI host {host}")

    editor_archive = download_checked(f"{name}.zip", folder, checksums)
    templates = download_checked(f"Godot_v{VERSION}_export_templates.tpz", folder, checksums)
    if host == "Darwin":
        subprocess.run(["ditto", "-x", "-k", editor_archive, folder], check=True)
    else:
        with zipfile.ZipFile(editor_archive) as bundle:
            bundle.extractall(folder)
    editor = folder / command
    editor.chmod(0o755)
    with Path(os.environ["GITHUB_OUTPUT"]).open("a", encoding="utf-8") as output:
        print(f"editor={editor.as_posix()}", file=output)
        print(f"templates={templates.as_posix()}", file=output)


if __name__ == "__main__":
    main()
