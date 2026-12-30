"""Run a synthetic shoot in two separate test builds. See Documentation/ShootRehearsal.md."""
from pathlib import Path
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PREFIX = "com.saketmanolkar.slate.shootcheck."


def build(work):
    for name in ("Shared", "Mac", "iPhone", "Slate.xcodeproj"):
        shutil.copytree(ROOT/name, work/name, ignore=shutil.ignore_patterns("xcuserdata", "project.xcworkspace"))
    private = work/"Seed/Private"
    private.mkdir(parents=True)
    shutil.copyfile(ROOT/"Seed/Private/Cloud.json", private/"Cloud.json")
    # Only the temporary project uses the test entry point and offline interceptor.
    main = work/"Shared/SlateApp.swift"
    ui = main.read_text()
    main.write_text((ROOT/"Tests/ShootRehearsal.swift").read_text() + "\n" + ui[ui.index("private struct FilmRoot"):])
    client = work/"Shared/SupabaseClient.swift"
    original = client.read_text()
    if original.count("configuration: .ephemeral") != 1:
        raise RuntimeError("Check test networking injection before running this suite")
    client.write_text(original.replace("configuration: .ephemeral", "configuration: RehearsalNetwork.configuration"))
    identifier = PREFIX + uuid.uuid4().hex
    (work/"identifier").write_text(identifier)
    for target, destination in [("Mac", "platform=macOS,arch=arm64"), ("iPhone", "generic/platform=iOS Simulator")]:
        log = work/(target+".log")
        with log.open("w") as stream:
            result = subprocess.run(["xcodebuild", "-project", "Slate.xcodeproj", "-scheme", "Slate-"+target,
                                     "-destination", destination, "-derivedDataPath", "Build"+target,
                                     "PRODUCT_BUNDLE_IDENTIFIER="+identifier, "build"],
                                    cwd=work, stdout=stream, stderr=subprocess.STDOUT)
        if result.returncode:
            raise RuntimeError(f"See {log}")
        print("Built isolated", target, flush=True)


def run(work, device, email, password, sessions=False):
    ident = (work/"identifier").read_text()
    if ident != PREFIX + uuid.UUID(ident.removeprefix(PREFIX)).hex or not email.endswith("@example.invalid"):
        raise ValueError("Expected an isolated build ID and disposable test email")
    credentials = json.dumps({"email": email, "password": password})
    mac = work/"BuildMac/Build/Products/Debug/Slate.app"
    phone = work/"BuildiPhone/Build/Products/Debug-iphonesimulator/Slate.app"
    for bundle in (mac, phone):
        plist = (bundle/"Contents" if bundle == mac else bundle)/"Info.plist"
        actual = subprocess.check_output(["plutil", "-extract", "CFBundleIdentifier", "raw", str(plist)], text=True)
        if actual.strip() != ident or any(bundle.rglob("index.json")):
            raise RuntimeError("Wrong test build")
    support = Path("Library/Application Support")/ident
    mac_root = Path.home()/support
    mac_root.mkdir(mode=0o700)
    with zipfile.ZipFile(mac_root/"example.fadein", "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("document.xml", """<document><paragraphs>
            <para><style basestyle="Scene Heading"/><text>INT. STUDIO</text></para>
            <para><style basestyle="Action"/><text>A key turns.</text></para>
            <para><style basestyle="Scene Heading"/><text>EXT. GARDEN</text></para>
            <para><style basestyle="Action"/><text>A door swings open.</text></para>
            </paragraphs></document>""")

    def sim(command, *args, capture=False, check=True):
        return subprocess.run(["xcrun", "simctl", command, device, *args], check=check, timeout=120,
                              capture_output=capture, text=True).stdout

    def phone_root():
        return Path(sim("get_app_container", ident, "data", capture=True).strip())/support

    def step(name, desktop=False, offline=False, expected=None):
        folder = mac_root if desktop else phone_root()
        folder.mkdir(mode=0o700, parents=True, exist_ok=True)
        result = folder/"result.txt"
        login = folder/"login.json"
        result.unlink(missing_ok=True)
        args = ["--step="+name]
        if offline:
            args.append("--offline")
        elif not sessions or name == "account-login":
            with open(login, "x", opener=lambda path, flags: os.open(path, flags, 0o600)) as handle:
                handle.write(credentials)
        proc = None
        try:
            if desktop:
                proc = subprocess.Popen([str(mac/"Contents/MacOS/Slate"), *args], cwd=work,
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            else:
                sim("launch", ident, *args)
            limit = time.monotonic()+90
            while not result.exists():
                if time.monotonic() >= limit or (proc and proc.poll() is not None):
                    raise RuntimeError(name+" failed before reporting a result")
                time.sleep(0.2)
            outcome = result.read_text()
            if not outcome.startswith("PASS "+name+" "):
                raise RuntimeError(outcome[:240])
            digest = outcome.split()[-1]
            if expected is not None and expected != digest:
                raise RuntimeError("Film changed during "+name)
            print("Mac" if desktop else "iPhone", outcome[:40], flush=True)
            return digest
        finally:
            login.unlink(missing_ok=True)
            if proc:
                proc.terminate()
                proc.wait(timeout=15)
            elif not desktop:
                sim("terminate", ident, capture=True, check=False)

    installed = False
    try:
        sim("install", str(phone))
        installed = True
        if sessions:
            for desktop in [True, False]:
                step("account-login", desktop=desktop)
                step("account-offline", desktop=desktop, offline=True)
                step("account-refresh", desktop=desktop)
            step("account-logout")
            step("account-empty", offline=True)
            step("account-refresh", desktop=True)
            step("account-logout", desktop=True)
            step("account-empty", desktop=True, offline=True)
            print("Passed independent Keychain sign-in, offline restart, renewal and device-only logout.")
            return
        first = step("prepare", desktop=True)
        step("sync", expected=first)
        shot = step("shoot", offline=True)
        step("restart", offline=True, expected=shot)
        archive = (phone_root()/"export.json").read_bytes()
        sim("install", str(phone))
        step("reinstall", offline=True, expected=shot)
        step("upload", expected=shot)
        step("post", desktop=True, expected=shot)
        step("review", desktop=True, offline=True, expected=shot)
        for clean in ("restore", "recover"):
            sim("uninstall", ident)
            installed = False
            sim("install", str(phone))
            installed = True
            if clean == "restore":
                folder = phone_root()
                folder.mkdir(mode=0o700, parents=True, exist_ok=True)
                (folder/"export.json").write_bytes(archive)
            step(clean, offline=clean == "restore", expected=shot)
        print("Passed the shoot rehearsal, install over existing data and two independent clean restores.")
    finally:
        if installed:
            sim("uninstall", ident)
        shutil.rmtree(mac_root)


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("simulator", help="Booted simulator UDID")
    args.add_argument("--sessions", action="store_true", help="Test Keychain and session renewal only")
    options = args.parse_args()
    address = os.environ["SLATE_TEST_EMAIL"]
    secret = sys.stdin.readline().rstrip("\r\n")
    if not secret or not address.endswith("@example.invalid"):
        raise ValueError("Use a disposable test identity")
    (ROOT/".build").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT/".build") as temporary:
        project = Path(temporary)
        build(project)
        run(project, str(uuid.UUID(options.simulator)).upper(), address, secret, sessions=options.sessions)
