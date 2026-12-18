#!/usr/bin/env python3
"""Export Call It On using the pinned Godot editor and release templates."""

import argparse
import configparser
from dataclasses import dataclass
import gzip
import json
from pathlib import Path
import platform
import shutil
import subprocess
import tarfile
import tempfile
import zipfile


GODOT_VERSION = "4.4.1.stable"
RELEASE_VERSION = "v0.2.0"
PROJECT_ROOT = Path(__file__).resolve().parents[1]


@dataclass(frozen=True)
class Target:
    preset: str
    template: str
    executable: str
    archive_suffix: str


TARGETS = {
    "windows": Target("Windows x64", "windows_release_x86_64.exe", "CallItOn.exe", "zip"),
    "linux": Target("Linux x86_64", "linux_release.x86_64", "CallItOn.x86_64", "tar.gz"),
    "macos": Target("macOS Universal", "macos.zip", "Call It On.app", "zip"),
}


def require_version(reported_version):
    version = reported_version.strip()
    if version != GODOT_VERSION and not version.startswith(GODOT_VERSION + "."):
        raise ValueError(f"Expected Godot {GODOT_VERSION}. Found {version!r}.")


def extract_templates(source, destination, selected):
    required = ["version.txt", *(target.template for target in selected)]
    destination.mkdir()
    if source.is_dir():
        for name in required:
            shutil.copyfile(source / name, destination / name)
    else:
        with zipfile.ZipFile(source) as bundle:
            for name in required:
                with bundle.open(f"templates/{name}") as member, (destination / name).open("wb") as output:
                    shutil.copyfileobj(member, output)
    require_version((destination / "version.txt").read_text(encoding="utf-8-sig"))


def configure_template_paths(project, templates, selected):
    preset_path = project / "export_presets.cfg"
    config = configparser.ConfigParser(interpolation=None)
    config.optionxform = str
    config.read(preset_path, encoding="utf-8")
    for target in selected:
        for section in config.sections():
            if config[section].get("name") == json.dumps(target.preset):
                path = (templates / target.template).as_posix()
                config[section + ".options"]["custom_template/release"] = json.dumps(path, ensure_ascii=False)
                break
        else:
            raise ValueError(f"Missing export preset {target.preset!r}.")
    with preset_path.open("w", encoding="utf-8") as output:
        config.write(output, space_around_delimiters=False)


def run_checked(command, *, cwd, timeout):
    result = subprocess.run(
        command, cwd=cwd, timeout=timeout, stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, encoding="utf-8", errors="replace",
    )
    print(result.stdout, end="", flush=True)
    if result.returncode or "ERROR:" in result.stdout:
        raise RuntimeError(f"Godot command failed: {command[1:]}")


def package_members(executable, pack):
    if executable.is_dir():
        members = []
        for path in executable.rglob("*"):
            if path.is_file():
                mode = 0o755 if path.stat().st_mode & 0o111 else 0o644
                members.append((path.relative_to(executable.parent).as_posix(), path, mode))
    else:
        members = [(executable.name, executable, 0o755), (pack.name, pack, 0o644)]
    for name in ["README.md", "THIRD_PARTY.md"]:
        path = PROJECT_ROOT / name
        if not path.is_file():
            raise FileNotFoundError(f"Missing release document {path}.")
        members.append((name, path, 0o644))
    license_dir = PROJECT_ROOT / "licenses"
    for name in ["Godot-LICENSE.txt", "Godot-COPYRIGHT.txt"]:
        if not (license_dir / name).is_file():
            raise FileNotFoundError(f"Missing license notice {license_dir / name}.")
    for path in license_dir.rglob("*"):
        if path.is_file() and not path.name.startswith("."):
            members.append((path.relative_to(PROJECT_ROOT).as_posix(), path, 0o644))
    return sorted(members)


def write_zip(path, members):
    with zipfile.ZipFile(path, "w") as archive:
        for name, source, mode in members:
            entry = zipfile.ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = (0o100000 | mode) << 16
            entry.compress_type = zipfile.ZIP_DEFLATED
            with source.open("rb") as data, archive.open(entry, "w") as member:
                shutil.copyfileobj(data, member)


def write_tar_gz(path, members):
    with path.open("wb") as output, gzip.GzipFile(filename="", fileobj=output, mode="wb", mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w") as archive:
            for name, source, mode in members:
                entry = tarfile.TarInfo(name)
                entry.mode = mode
                entry.size = source.stat().st_size
                with source.open("rb") as data:
                    archive.addfile(entry, data)


def smoke_archive(archive, target, extracted):
    extracted.mkdir()
    if target == TARGETS["macos"]:
        subprocess.run(["ditto", "-x", "-k", archive, extracted], check=True)
        app = extracted / target.executable
        subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
        binary = app / "Contents" / "MacOS" / app.stem
        subprocess.run(["lipo", binary, "-verify_arch", "arm64", "x86_64"], check=True)
        run_checked([str(binary), "--headless", "--quit-after", "8"], cwd=extracted, timeout=45)
        return
    if target.archive_suffix == "zip":
        with zipfile.ZipFile(archive) as release:
            release.extractall(extracted)
    else:
        with tarfile.open(archive, "r:gz") as release:
            for entry in release.getmembers():
                output = extracted / entry.name
                output.parent.mkdir(exist_ok=True, parents=True)
                with release.extractfile(entry) as source, output.open("wb") as destination:
                    shutil.copyfileobj(source, destination)
                output.chmod(entry.mode)
    run_checked([str(extracted / target.executable), "--headless", "--quit-after", "8"], cwd=extracted, timeout=45)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True, help="Path to the pinned Godot editor binary.")
    parser.add_argument("--templates", type=Path, required=True, help="Official .tpz bundle or its extracted templates directory.")
    parser.add_argument("--output-dir", type=Path, default=PROJECT_ROOT / "build" / "dist")
    parser.add_argument("--platform", choices=[*TARGETS, "both", "all"], default="both",
                        help="Default 'both' builds Windows and Linux. Use 'all' on a Mac for all three.")
    parser.add_argument("--smoke", action="store_true", help="Extract and launch one archive headlessly on its native host.")
    args = parser.parse_args()
    host = "macos" if platform.system() == "Darwin" else platform.system().lower()
    if args.platform in {"macos", "all"} and host != "macos":
        parser.error("Build the ad hoc signed macOS application on a Mac.")
    if args.platform == "both":
        selected = {key: TARGETS[key] for key in ("windows", "linux")}
    elif args.platform == "all":
        selected = TARGETS
    else:
        selected = {args.platform: TARGETS[args.platform]}
    if args.smoke and (args.platform != host or (host != "macos" and platform.machine().lower() not in {"x86_64", "amd64"})):
        parser.error("--smoke requires the matching native host and a single platform.")

    godot = args.godot.resolve(strict=True)
    version = subprocess.check_output([str(godot), "--version"], encoding="utf-8", timeout=30)
    require_version(version)
    output_dir = args.output_dir.resolve()
    output_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="call-it-on-", dir=output_dir) as temporary:
        scratch = Path(temporary)
        project = scratch / "project"
        templates = scratch / "templates"
        extract_templates(args.templates.resolve(strict=True), templates, selected.values())
        shutil.copytree(
            PROJECT_ROOT, project,
            ignore=shutil.ignore_patterns(".git", ".github", ".godot", ".DS_Store", "build", scratch.name),
        )
        configure_template_paths(project, templates, selected.values())
        base = [str(godot), "--headless", "--path", str(project)]
        run_checked([*base, "--editor", "--import"], cwd=project, timeout=180)

        for key, target in selected.items():
            exported = scratch / key
            exported.mkdir()
            executable = exported / target.executable
            run_checked([*base, "--export-release", target.preset, str(executable)], cwd=project, timeout=180)
            if key == "macos":
                pack = executable / "Contents" / "Resources" / (executable.stem + ".pck")
            else:
                pack = executable.with_suffix(".pck")
            with pack.open("rb") as data:
                if data.read(4) != b"GDPC":
                    raise ValueError(f"Invalid Godot data pack {pack}.")
            arch = "universal" if key == "macos" else "x86_64"
            archive = scratch / f"call-it-on-{RELEASE_VERSION}-{key}-{arch}.{target.archive_suffix}"
            members = package_members(executable, pack)
            if target.archive_suffix == "zip":
                write_zip(archive, members)
            else:
                write_tar_gz(archive, members)
            if args.smoke:
                smoke_archive(archive, target, scratch / "smoke")
            archive.replace(output_dir / archive.name)
            print(f"Packaged {output_dir / archive.name}", flush=True)


if __name__ == "__main__":
    main()
