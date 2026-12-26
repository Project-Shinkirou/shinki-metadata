#!/usr/bin/env python3
"""Add verified runtime catalog records from registered producers' public releases."""

import argparse
import base64
from concurrent.futures import ThreadPoolExecutor
from functools import partial
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from urllib.parse import quote
import zipfile


GITHUB = "https://github.com/"
REPO = re.compile(r"Project-Shinkirou/[A-Za-z0-9_][A-Za-z0-9_.-]{0,99}")
TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.+-]{0,127}")
SHA = re.compile(r"[0-9a-f]{64}")
PRERELEASE_CORES = {"shinki.emu.cmvs", "shinki.emu.musica"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def github(path, paginated=False):
    flags = ["--paginate", "--slurp"] if paginated else []
    return json.loads(subprocess.check_output(["gh", "api", *flags, path], timeout=60))


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def semver(version):
    match = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)(?:-([a-zA-Z0-9.-]+))?(?:\+[a-zA-Z0-9.-]+)?", version)
    require(match, f"invalid product version: {version}")
    major, minor, patch, prerelease = match.groups()
    identifiers = tuple(
        (0, int(part)) if part.isdigit() else (1, part)
        for part in prerelease.split(".")
    ) if prerelease else ()
    return int(major), int(minor), int(patch), prerelease is None, identifiers


def release_order(row):
    if "identity" in row:
        return row["identity"]["release_sequence"]
    return semver(row["version"])


def safe_component(value):
    return TOKEN.fullmatch(value) and ".." not in value and not value.endswith(".")


def has_web(release):
    return any(a["name"].endswith("-web-wasm32.zip") for a in release["assets"])


def stable_v3(plugin, release):
    return (not release["prerelease"]
            and "<!-- shinki-emu-channel: abi4-preview -->" not in (release.get("body") or "")
            and eligible_release(plugin, release))


def assets_for(release, repo, plugin, web_target=None):
    if web_target is None and has_web(release):
        return {}  # Never import the native subset of a joint release into v2.
    tag = release["tag_name"]
    slug = plugin.lower().replace(".", "-").replace("_", "-")
    assets = {}
    for asset in release["assets"]:
        matrix = dict(PLATFORMS)
        if web_target is not None:
            matrix[web_target] = "web-wasm32"
        for target, platform in matrix.items():
            name = asset["name"]
            prefix = f"shinki-emu-core-{slug}-"
            suffix = f"-{platform}.zip"
            if not (name.startswith(prefix) and name.endswith(suffix)):
                continue
            version = name.removeprefix(prefix).removesuffix(suffix)
            require(safe_component(tag) and safe_component(version) and platform not in assets,
                    f"{repo}/{tag}: unsafe or duplicate catalog asset {name}")
            expected_url = f"{GITHUB}{repo}/releases/download/{tag}/{name}"
            digest = asset.get("digest") or ""
            require(asset["state"] == "uploaded" and asset["browser_download_url"] == expected_url
                    and 0 < asset["size"] <= MAX_ARCHIVE and digest.startswith("sha256:")
                    and SHA.fullmatch(digest.removeprefix("sha256:")),
                    f"{repo}/{tag}: incomplete GitHub asset metadata for {name}")
            assets[platform] = (target, version, name, expected_url, asset["size"], digest.removeprefix("sha256:"))
    require(len({asset[1] for asset in assets.values()}) <= 1,
            f"{repo}/{tag}: package versions differ across targets")
    return assets


CMVS_TAG = "snapshot-7887d98425ad-shinki-6"
CMVS_SOURCE = "7887d98425ad15e22f993111d293fbc7a41ab54c"
CMVS_ADAPTER = "fa6cc348112cb7ab89fd393dc8c8b3cabf008f6d"


def verify_cmvs_allocation(repo, plugin, tag, commit, identity):
    # Other producers retain their own release policies. This allocation cannot be borrowed.
    if tag != CMVS_TAG and commit != CMVS_ADAPTER and not (
            plugin == "cmvs-rs" and identity and
            (identity.get("release_sequence") == 6 or
             identity.get("upstream", {}).get("commit") == CMVS_SOURCE)):
        return
    require(repo == "Project-Shinkirou/cmvs-rs" and plugin == "cmvs-rs"
            and tag == CMVS_TAG and commit == CMVS_ADAPTER and identity == {
                "upstream": dict(repo=GITHUB + "Shizuku-in/cmvs-rs", ref_kind="branch",
                                 ref_name="main", commit=CMVS_SOURCE),
                "adapter": dict(repo=GITHUB + repo, branch="shinki", commit=CMVS_ADAPTER),
                "release_sequence": 6,
            }, "incorrect cmvs-rs fork snapshot allocation")


ARTEMIS_TAG = "snapshot-eead53799b3a-shinki-17"
ARTEMIS_SOURCE = "eead53799b3add392d8acd7a6f15a26e59147330"
ARTEMIS_ADAPTER = "662ba51a248079b46b9175d4debf8cacd1781c30"


ARTEMIS_MOBILE_TAG = "snapshot-eead53799b3a-shinki-18"
ARTEMIS_MOBILE_ADAPTER = "ea980feb0d4afc4064007707688c160cd061d121"


def verify_artemis_allocation(repo, plugin, tag, commit, identity):
    if (tag == ARTEMIS_MOBILE_TAG or commit == ARTEMIS_MOBILE_ADAPTER or
            (plugin == "art3m1s-core" and identity and identity.get("release_sequence") == 18)):
        require(repo == "Project-Shinkirou/art3m1s-core" and plugin == "art3m1s-core"
                and tag == ARTEMIS_MOBILE_TAG and commit == ARTEMIS_MOBILE_ADAPTER and identity == {
                    "upstream": dict(repo=GITHUB + "Alphaly2K/art3m1s-core", ref_kind="branch",
                                     ref_name="master", commit=ARTEMIS_SOURCE),
                    "adapter": dict(repo=GITHUB + repo, branch="shinki", commit=ARTEMIS_MOBILE_ADAPTER),
                    "release_sequence": 18,
                }, "incorrect art3m1s-core mobile snapshot allocation")
        return
    # Other producers retain their own release policies. This allocation cannot be borrowed.
    if tag != ARTEMIS_TAG and commit != ARTEMIS_ADAPTER and not (
            plugin == "art3m1s-core" and identity and
            (identity.get("release_sequence") == 17 or
             identity.get("upstream", {}).get("commit") == ARTEMIS_SOURCE)):
        return
    require(repo == "Project-Shinkirou/art3m1s-core" and plugin == "art3m1s-core"
            and tag == ARTEMIS_TAG and commit == ARTEMIS_ADAPTER and identity == {
                "upstream": dict(repo=GITHUB + "Alphaly2K/art3m1s-core", ref_kind="branch",
                                 ref_name="master", commit=ARTEMIS_SOURCE),
                "adapter": dict(repo=GITHUB + repo, branch="shinki", commit=ARTEMIS_ADAPTER),
                "release_sequence": 17,
            }, "incorrect art3m1s-core fork snapshot allocation")


def web_runtime_source(repo, commit, native):
    """Resolve the optional Web-only implementation list at the exact release commit."""
    # A missing override means the full native descriptor. A failed lookup must
    # never be interpreted as absence, or a subset could silently get expanded.
    from stage_core import MAX_MANIFEST, decode_json, web_runtime_subset
    tree = github(f"repos/{repo}/git/trees/{commit}")
    require(not tree["truncated"], "incomplete producer tree")
    folders = [e for e in tree["tree"] if e["path"] == ".shinki"]
    require(len(folders) == 1 and folders[0]["type"] == "tree", "missing producer directory")
    files = github(f"repos/{repo}/git/trees/{folders[0]['sha']}")
    require(not files["truncated"], "incomplete descriptor directory")
    matches = [e for e in files["tree"] if e["path"] == "web-runtime.json"]
    if not matches:
        return native
    require(len(matches) == 1 and matches[0]["type"] == "blob"
            and matches[0]["mode"] in ("100644", "100755")
            and 0 < matches[0]["size"] <= MAX_MANIFEST, "invalid Web runtime descriptor")
    entry = matches[0]
    blob = github(f"repos/{repo}/git/blobs/{entry['sha']}")
    require(blob["sha"] == entry["sha"] and blob["encoding"] == "base64", "unexpected Web descriptor blob")
    raw = base64.b64decode(blob["content"])
    require(len(raw) == entry["size"], "truncated Web runtime descriptor")
    return web_runtime_subset(native, decode_json(raw))


def verified_v3_rows(repo, plugin, release, assets, license_id, web_target=None, mirror=None):
    tag = release["tag_name"]
    def ids(record):
        selected = {asset[2] for asset in assets.values()}
        pairs = [(a["name"], a.get("id")) for a in record["assets"] if a["name"] in selected]
        values = [i for _, i in pairs]
        require(type(record.get("id")) is int and record["id"] > 0 and
                all(type(i) is int and i > 0 for i in values) and
                len(set(values)) == len(pairs) == len(selected), "invalid release or asset IDs")
        return sorted(pairs)
    original_ids = ids(release)
    commit = tagged_commit(repo, tag)
    require(f"{GITHUB}{repo}/tree/{commit}" in (release["body"] or ""),
            f"{repo}/{tag}: release does not identify the tagged producer commit")
    blob = github(f"repos/{repo}/contents/.shinki/runtime.json?ref={commit}")
    defined = json.loads(base64.b64decode(blob["content"]))
    web_source = web_runtime_source(repo, commit, defined) if web_target else None
    rows = []
    for platform, asset in sorted(assets.items()):
        target, version, _, url, size, digest = asset
        with tempfile.TemporaryDirectory(prefix="core-catalog-") as directory:
            manifest = read_package(repo, commit, plugin, asset, Path(directory))
            if mirror is not None and target == web_target:
                mirror.mkdir(parents=True, exist_ok=True)
                dest = mirror / (digest + ".zip")
                if dest.exists():
                    require(hashlib.sha256(dest.read_bytes()).hexdigest() == digest, "mirror collision")
                else:
                    dest.write_bytes((Path(directory) / asset[2]).read_bytes())
        require(manifest["abi"] == "shinki.emu.native.c.v4", "expected ABI v4 release")
        spec = web_source if target == web_target else defined
        require(manifest["schema"] == SCHEMA_V2 and manifest["runtime"] == runtime_for_target(spec, target),
                f"{repo}/{tag}/{platform}: runtime manifest differs from tagged source")
        row = dict(plugin_id=plugin, version=version, abi=manifest["abi"], platform=platform,
                   url=url, size=size, sha256=digest, license=license_id, release_tag=tag,
                   runtime=manifest["runtime"], repo=f"{GITHUB}{repo}")
        if "identity" in manifest:
            row["identity"] = manifest["identity"]
        verify_cmvs_allocation(repo, plugin, tag, commit, row.get("identity"))
        verify_artemis_allocation(repo, plugin, tag, commit, row.get("identity"))
        rows.append(row)
    require(all(row.get("identity") == rows[0].get("identity") for row in rows),
            f"{repo}/{tag}: package identities differ across targets")
    current = github(f"repos/{repo}/releases/tags/{quote(tag, safe='')}")
    require(stable_v3(plugin, current)
            and current["tag_name"] == tag and ids(current) == original_ids
            and current["id"] == release["id"] and current["prerelease"] == release["prerelease"]
            and assets_for(current, repo, plugin, web_target) == assets and tagged_commit(repo, tag) == commit,
            f"{repo}/{tag}: release changed during verification")
    return rows


def early_release_rows(release, plugin, pin, mirror):
    """Authenticate pre-CoreKit filenames against reviewed GitHub asset IDs and bytes."""
    import stat
    from core_runtime import validate_runtime
    from stage_core import MAX_ENTRIES, MAX_EXTRACTED, WEB_TARGETS, portable
    repo, tag = pin["repo"], pin["tag"]
    public = {a["name"]: a for a in release["assets"]}
    expected = pin["assets"]
    require(release["id"] == pin["release_id"] and len(public) == len(release["assets"]) == len(expected)
            and set(public) == {a["name"] for a in expected.values()}, "historical asset set changed")
    rows = []
    for platform, asset in sorted(expected.items()):
        target, name = asset["target"], asset["name"]
        url = f"{repo}/releases/download/{tag}/{name}"
        item = public[name]
        size, digest = asset["size"], asset["sha256"]
        require((PLATFORMS | WEB_TARGETS).get(target) == platform and
                (item["state"], item["id"], item["size"], item["digest"], item["browser_download_url"]) ==
                ("uploaded", asset["id"], size, "sha256:" + digest, url), "historical release asset changed")
        with tempfile.TemporaryDirectory(prefix="early-catalog-") as tmp:
            folder = Path(tmp)
            _, manifest = download_manifest((target, tag, name, url, size, digest), folder)
            require(manifest["schema"] == SCHEMA_V2 and manifest["abi"] == "shinki.emu.native.c.v4"
                    and manifest["plugin_id"] == plugin and manifest["version"] == tag
                    and "identity" not in manifest, "historical package identity mismatch")
            validate_runtime(manifest["runtime"], target, PLATFORMS.keys() | WEB_TARGETS.keys())
            files = {portable(f["path"]): f["sha256"] for f in manifest["files"]}
            require(len({key.lower() for key in files}) == len(manifest["files"])
                    and manifest["library"] in files and "core.json" not in files
                    and any(key.startswith("licenses/") for key in files), "invalid historical manifest")
            with zipfile.ZipFile(folder / name) as archive:
                entries = archive.infolist()
                require(len(entries) == len(files) + 1 <= MAX_ENTRIES
                        and sum(e.file_size for e in entries) <= MAX_EXTRACTED
                        and set(archive.namelist()) == set(files) | {"core.json"}
                        and all(not e.is_dir() and not stat.S_ISLNK(e.external_attr >> 16) for e in entries),
                        "invalid historical ZIP roster")
                for key, sha in files.items():
                    with archive.open(key) as stream:
                        require(hashlib.file_digest(stream, "sha256").hexdigest() == sha, "bad historical file digest")
                if "source-commit.txt" in files:
                    require(archive.read("source-commit.txt") == pin["commit"].encode(), "wrong historical source")
                if target in WEB_TARGETS:
                    spec = json.loads(archive.read("web.json"))
                    require(all(e.compress_type == zipfile.ZIP_STORED for e in entries)
                            and {"bindings.js", "adapter.js", "shinki_emu_core.wasm"} <= files.keys()
                            and manifest["library"] == "shinki_emu_core.wasm"
                            and (spec["plugin_id"], spec["version"], spec["target"], spec["abi_layout"]) ==
                            (plugin, tag, target, "53484b4900040002"), "wrong historical Web profile")
                    if mirror is not None:
                        mirror.mkdir(parents=True, exist_ok=True)
                        dest = mirror / (digest + ".zip")
                        if not dest.exists():
                            dest.write_bytes((folder / name).read_bytes())
                        require(hashlib.sha256(dest.read_bytes()).hexdigest() == digest, "mirror collision")
            rows.append(dict(plugin_id=plugin, version=tag, abi=manifest["abi"], platform=platform,
                             url=url, size=size, sha256=digest, license=pin["license"], release_tag=tag,
                             runtime=manifest["runtime"], repo=repo))
    return rows


def public_v3(root, plugin, assigned, tag, mirror=None):
    repo = assigned.removeprefix(GITHUB)
    require(REPO.fullmatch(repo) and assigned == GITHUB + repo and safe_component(tag), "invalid source")
    release = github(f"repos/{repo}/releases/tags/{quote(tag, safe='')}")
    require(release["tag_name"] == tag and
            stable_v3(plugin, release), "expected published stable release")
    pin = read_json(Path(__file__).with_name("early-releases.json")).get(plugin)
    if pin and tag == pin["tag"]:
        require(assigned == pin["repo"] and tagged_commit(repo, tag) == pin["commit"],
                "historical source changed")
        rows = early_release_rows(release, plugin, pin, mirror)

        def asset_identity(value):
            return sorted((a["id"], a["name"], a["size"], a["digest"], a["state"], a["browser_download_url"])
                          for a in value["assets"])

        current = github(f"repos/{repo}/releases/tags/{quote(tag, safe='')}")
        require(stable_v3(plugin, current) and current["id"] == release["id"]
                and current["tag_name"] == tag and asset_identity(current) == asset_identity(release)
                and tagged_commit(repo, tag) == pin["commit"], "historical release changed")
        return rows
    from stage_core import WEB_TARGETS
    engines = root / "engines"
    licenses = {read_json(path)["license"] for base in ("runtime-cores", "cores")
                for path in (engines / base / plugin).glob("*/*.json")}
    # Each new license decision is bound to an exact public producer, tag and commit.
    reviewed = read_json(Path(__file__).with_name("reviewed-producers.json")).get(plugin, {}).get(tag)
    if reviewed:
        require(reviewed["repo"] == assigned and tagged_commit(repo, tag) == reviewed["commit"],
                "reviewed producer source differs from tagged commit")
        licenses = {reviewed["license"]}
    # Archived shinki-leaf packages predate the new upstream license.
    elif (plugin, repo) == ("whitealbum2-Android", "Project-Shinkirou/whitealbum2-Android"):
        require(tag == "0.3.3-native-development-shinki-7" and
                tagged_commit(repo, tag) == "1d4d844a5b6ac191f36e26a921852ba951397f30",
                "unreviewed whitealbum2-Android source or license")
        licenses = {"LicenseRef-WA2-Noncommercial-NoClaude-1.1"}
    if not licenses and (plugin, repo, tag) == ("sgre-rs", "Project-Shinkirou/sgre-rs", "0.1.1"):
        require(tagged_commit(repo, tag) == "10f9ea702123927db5dd81a1aa8d4fb8941efef5",
                "unreviewed Kaleido source")
        licenses.add("GPL-3.0-only")
    if not licenses and (plugin, repo, tag) == (
            "shinki.emu.ig-engine", "Project-Shinkirou/shinki-emu-ig-engine", "0.1.1"):
        require(tagged_commit(repo, tag) == "1740875a6d8fd6e627557ca6df8746b4d37360a0",
                "unreviewed IG Engine source")
        licenses.add("GPL-3.0-only")
    if not licenses and (plugin, repo, tag) == (
            "shinki.emu.kid-engine", "Project-Shinkirou/shinki-emu-kid-engine", "0.1.0"):
        require(tagged_commit(repo, tag) == "c620b75268914ccf464d3fafc27ebd6b246eaf79",
                "unreviewed KID source")
        licenses.add("GPL-3.0-only")
    if not licenses and (plugin, repo, tag) == (
            "shinki.emu.hunex-ps", "Project-Shinkirou/shinki-emu-hunex-ps", "0.1.0"):
        require(tagged_commit(repo, tag) == "5362be74431f93a2ffe864c7474e120b365bf44b",
                "unreviewed HuneX PS source")
        licenses.add("GPL-3.0-only")
    # FlyingShine DSF first shipped as an ABI-v4-only product in the v3 catalog.
    if not licenses and (plugin, repo, tag) == (
            "shinki.emu.flyingshine-dsf",
            "Project-Shinkirou/shinki-emu-flyingshine-dsf",
            "0.1.0"):
        require(tagged_commit(repo, tag) == "131150d002951a677e1a3b48c27b76ecbfc8f4a2",
                "unreviewed FlyingShine source")
        licenses.add("GPL-3.0-only")
    # NP2kai first shipped on v3. Both linked packages include the GPL-only
    # SDK and component notices. Do not invent a legacy release for this pin.
    if not licenses and (plugin, repo, tag) == ("NP2kai", "Project-Shinkirou/NP2kai", "0.86.0-shinki-3"):
        require(tagged_commit(repo, tag) == "5e2ddd0ece15c2f1d0083a8f8b37495fd6a3cdb8",
                "unreviewed NP2kai source")
        licenses.add("GPL-3.0-only with upstream component notices")
    if not licenses and (plugin, repo, tag) == ("ppsspp", "Project-Shinkirou/ppsspp", "2.0.1-shinki-3"):
        require(tagged_commit(repo, tag) == "29866a59252baeeda576d953541ec9af041216dc",
                "unreviewed PPSSPP source")
        licenses.add("GPL-2.0-or-later")
    if (plugin, repo, tag) == ("shinki.emu.hunex-ps", "Project-Shinkirou/shinki-emu-hunex-ps", "0.1.1"):
        require(tagged_commit(repo, tag) == "15edea834243aad419a3a8f06d98ebc1834a0245", "unreviewed hunex-ps source")
        licenses.add("GPL-3.0-only")
    if (plugin, repo, tag) == ("shinki.emu.kid-engine", "Project-Shinkirou/shinki-emu-kid-engine", "0.1.1"):
        require(tagged_commit(repo, tag) == "40ca8dbaaa344df3de4e9cd2694cb4f6aeb4df91", "unreviewed kid-engine source")
        licenses.add("GPL-3.0-only")
    if (plugin, repo, tag) == ("shinki.emu.ig-engine", "Project-Shinkirou/shinki-emu-ig-engine", "0.1.2"):
        require(tagged_commit(repo, tag) == "a7c6d3b7bc943ecf3fe4a62c43b616b2373a5e4b", "unreviewed ig-engine source")
        licenses.add("GPL-3.0-only")
    if (plugin, repo, tag) == ("shinki.emu.flyingshine-dsf", "Project-Shinkirou/shinki-emu-flyingshine-dsf", "0.1.1"):
        require(tagged_commit(repo, tag) == "b4b432829a94cc606c3e5001c501fe47693dbdfe", "unreviewed flyingshine-dsf source")
        licenses.add("GPL-3.0-only")
    native_sources = {
        ("NP2kai", "Project-Shinkirou/NP2kai", "0.86.0-shinki-6"): "53d5f43e754d3d1a1aa11b32c298220536a6cd8f",
        ("ppsspp", "Project-Shinkirou/ppsspp", "2.0.1-shinki-7"): "087a4d4bb0f6575b0e87fb782e7f0da5d783ba11",
        ("ppsspp", "Project-Shinkirou/ppsspp", "2.0.1-shinki-5"): "8c7b934c546d7dfb748292fdab3e707f78d4adf5",
        ("NP2kai", "Project-Shinkirou/NP2kai", "0.86.0-shinki-5"): "68310ceaade64f9b8c98a3fbd5dbae214935c999",
        ("NP2kai", "Project-Shinkirou/NP2kai", "0.86.0-shinki-4"): "b312746c707f22c09ef53f792ad443a5b0f9a970",
        ("ppsspp", "Project-Shinkirou/ppsspp", "2.0.1-shinki-4"): "cf5d07fc630899cb79a78c7ab133b7e150085c4b",
    }
    if (plugin, repo, tag) in native_sources:
        require(tagged_commit(repo, tag) == native_sources[plugin, repo, tag], "unexpected native producer source")
        licenses.add("GPL-3.0-only with upstream component notices")
    require(len(licenses) == 1, "reviewed license required")
    web = None
    if has_web(release):
        commit = tagged_commit(repo, tag)
        blob = github(f"repos/{repo}/contents/.shinki/web-target.json?ref={commit}")
        web = json.loads(base64.b64decode(blob["content"]))["target"]
        require(web in WEB_TARGETS, "unsupported Web target")
    assets = assets_for(release, repo, plugin, web)
    require(assets and (web is None or "web-wasm32" in assets), "missing release assets")
    require(all(asset[1] == tag for asset in assets.values()) or not plugin.startswith("shinki.emu."),
            "product version differs from release tag")
    return verified_v3_rows(repo, plugin, release, assets, next(iter(licenses)), web, mirror)


def main_v3():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, required=True, help="shinki-metadata checkout")
    parser.add_argument("--corekit", type=Path, required=True, help="trusted pinned CoreKit checkout")
    modes = parser.add_mutually_exclusive_group(required=True)
    modes.add_argument("--stage-v3", type=Path)
    modes.add_argument("--refresh-v3", action="store_true")
    args = parser.parse_args()
    sys.path.insert(0, str(args.corekit.resolve() / "tools" / "core-ci"))
    global MAX_ARCHIVE, MAX_MANIFEST, PLATFORMS, SCHEMA_V2, verify_standalone
    from stage_core import MAX_ARCHIVE, MAX_MANIFEST, PLATFORMS
    from core_runtime import SCHEMA_V2
    from verify_core_asset import verify_standalone

    engines = args.root / "engines"
    assignments = sorted((engines / "producers").glob("*.json"))
    require(assignments, "no producer assignments found")
    from stage_core import WEB_TARGETS
    from catalog_v3 import archived_assets, stage
    if args.stage_v3:
        commit = subprocess.check_output(["git", "-C", args.root, "rev-parse", "HEAD"], text=True).strip()
        stage(args.root, args.stage_v3, commit, PLATFORMS | WEB_TARGETS,
              partial(public_v3, args.root, mirror=args.stage_v3 / "assets"))
        return
    historical = {(plugin, row["tag"]) for plugin, row in
                  read_json(Path(__file__).with_name("early-releases.json")).items()}
    for assignment in assignments:
        plugin = assignment.stem
        assigned = read_json(assignment)["repo"]
        repo = assigned.removeprefix(GITHUB)
        require(REPO.fullmatch(repo) and assigned == GITHUB + repo, "invalid assignment")
        history = [read_json(path) for path in (engines / "runtime-cores" / plugin).glob("*/*.json")]
        previous = [read_json(path) for path in (engines / "cores" / plugin).glob("*/*.json")]
        for page in github(f"repos/{repo}/releases?per_page=100", paginated=True):
            for release in page:
                if not stable_v3(plugin, release):
                    continue
                # The first standalone build predates producer registration. Its
                # non-catalog Web ZIP also ends in -web-wasm32.zip.
                if (plugin, repo, release["tag_name"], release.get("id")) == (
                        "sgre-rs", "Project-Shinkirou/sgre-rs", "v0.1.0", 495743457):
                    continue
                candidates = assets_for(release, repo, plugin)
                if (plugin, release["tag_name"]) not in historical and not has_web(release) and (not candidates or archived_assets(release, candidates, history)
                                              or archived_assets(release, candidates, previous, pre_runtime=True)
                                              or legacy_only(candidates)):
                    continue
                for row in public_v3(args.root, plugin, assigned, release["tag_name"]):
                    path = engines / "catalog-v3" / plugin / row["platform"] / (row["version"] + ".json")
                    path.parent.mkdir(exist_ok=True, parents=True)
                    if path.exists():
                        require(read_json(path) == row, "published slot changed")
                    else:
                        with path.open("x", encoding="utf-8") as stream:
                            json.dump(row, stream, indent=2)
    return


def tagged_commit(repo, tag):
    obj = github(f"repos/{repo}/git/ref/tags/{quote(tag, safe='')}")["object"]
    for _ in range(8):
        if obj["type"] != "tag":
            break
        obj = github(f"repos/{repo}/git/tags/{obj['sha']}")["object"]
    require(obj["type"] == "commit" and re.fullmatch(r"[0-9a-f]{40}", obj["sha"]),
            f"{repo}/{tag}: tag must resolve to a commit")
    return obj["sha"]


def legacy_only(assets):
    """Discovery only. Authenticate every archive before ignoring an unindexed v3 release."""
    for index, asset in enumerate(assets.values()):
        with tempfile.TemporaryDirectory(prefix="catalog-abi-") as tmp:
            _, manifest = download_manifest(asset, Path(tmp))
        if index == 0 and manifest.get("abi") == "shinki.emu.native.c.v4":
            return False  # Public verification still checks every target and the source.
        require(manifest.get("abi") == "shinki.emu.native.c.v3", "unknown or mixed release ABI")
    return True


def download_manifest(asset, folder):
    target, version, name, url, size, digest = asset
    path = folder / name
    subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location",
                    "--proto", "=https", "--proto-redir", "=https", "--connect-timeout", "15",
                    "--max-time", "180", "--retry", "2", "--retry-max-time", "240",
                    "--max-filesize", str(size), "--output", str(path), url],
                   check=True, timeout=300)
    with path.open("rb") as source:
        require(path.stat().st_size == size and hashlib.file_digest(source, "sha256").hexdigest() == digest,
                f"{name}: download differs from GitHub size or digest")
    with zipfile.ZipFile(path) as package:
        info = package.getinfo("core.json")
        require(info.file_size <= MAX_MANIFEST, f"{name}: oversized package manifest")
        raw = package.read(info)
    return raw, json.loads(raw)


def read_package(repo, commit, plugin, asset, folder, *, legacy=False):
    target, version, name, url, size, digest = asset
    raw, manifest = download_manifest(asset, folder)
    # Route only after authenticating the archive digest. No ABI-v4 data
    # enters the legacy catalog. The v3 catalog verifies it independently.
    if legacy and manifest.get("abi") == "shinki.emu.native.c.v4":
        return None
    receipt = dict(repo=f"{GITHUB}{repo}", commit=commit, plugin_id=plugin, target=target,
                   version=version, manifest_sha256=hashlib.sha256(raw).hexdigest(),
                   archive=dict(name=name, size=size, sha256=digest))
    (folder / "core.json").write_bytes(raw)
    (folder / "receipt.json").write_text(json.dumps(receipt), encoding="utf-8")
    verify_standalone(folder, plugin, target)
    return manifest


def runtime_for_target(spec, target):
    context = spec["android_context"]
    if isinstance(context, dict):
        if target.endswith("-android"):
            require(target in context, f"runtime descriptor does not cover {target}")
        context = context.get(target, "optional")
    elif not target.endswith("-android"):
        context = "optional"
    return {**spec, "target": target, "android_context": context}


def verified_rows(repo, plugin, release, assets, license_id):
    tag = release["tag_name"]
    commit = tagged_commit(repo, tag)
    require(f"{GITHUB}{repo}/tree/{commit}" in (release["body"] or ""),
            f"{repo}/{tag}: release does not identify the tagged producer commit")
    blob = github(f"repos/{repo}/contents/.shinki/runtime.json?ref={commit}")
    defined = json.loads(base64.b64decode(blob["content"]))
    rows = []
    for platform, asset in sorted(assets.items()):
        target, version, _, url, size, digest = asset
        with tempfile.TemporaryDirectory(prefix="core-catalog-") as directory:
            manifest = read_package(repo, commit, plugin, asset, Path(directory), legacy=True)
        if manifest is None:
            return []
        require(manifest["schema"] == SCHEMA_V2 and manifest["runtime"] == runtime_for_target(defined, target),
                f"{repo}/{tag}/{platform}: runtime manifest differs from tagged source")
        row = dict(plugin_id=plugin, version=version, abi=manifest["abi"], platform=platform,
                   url=url, size=size, sha256=digest, license=license_id, release_tag=tag,
                   runtime=manifest["runtime"], repo=f"{GITHUB}{repo}")
        if "identity" in manifest:
            row["identity"] = manifest["identity"]
        rows.append(row)
    require(all(row.get("identity") == rows[0].get("identity") for row in rows),
            f"{repo}/{tag}: package identities differ across targets")
    current = github(f"repos/{repo}/releases/tags/{quote(tag, safe='')}")
    require(not current["draft"] and current["published_at"]
            and current["id"] == release["id"] and current["prerelease"] == release["prerelease"]
            and assets_for(current, repo, plugin) == assets and tagged_commit(repo, tag) == commit,
            f"{repo}/{tag}: release changed during verification")
    return rows


def eligible_release(plugin, release):
    if release["draft"] or not release["published_at"]:
        return False
    if plugin == "crysirror-nightly":
        return release["prerelease"] and bool(re.fullmatch(
            r"nightly-[1-9][0-9]*-[0-9a-f]{12}", release["tag_name"]))
    if plugin == "CrySirror" and release["tag_name"].startswith("nightly-"):
        return False
    return not release["prerelease"] or plugin in PRERELEASE_CORES


def discover(root, assignment):
    plugin = assignment.stem
    assigned_url = read_json(assignment)["repo"]
    repo = assigned_url.removeprefix(GITHUB)
    require(assigned_url.startswith(GITHUB) and safe_component(plugin)
            and REPO.fullmatch(repo) and ".." not in repo
            and not repo.lower().endswith(".git"), f"invalid producer assignment {assignment}")
    runtime = [read_json(path) for path in (root / "runtime-cores" / plugin).glob("*/*.json")]
    legacy = [read_json(path) for path in (root / "cores" / plugin).glob("*/*.json")]

    pages = github(f"repos/{repo}/releases?per_page=100", paginated=True)
    published = (release for page in pages for release in page
                 if eligible_release(plugin, release))
    for release in sorted(published, key=lambda item: (item["published_at"], item["id"]), reverse=True):
        assets = assets_for(release, repo, plugin)
        if assets:
            break
    else:
        return []

    tag = release["tag_name"]
    require({row["platform"] for row in runtime} <= assets.keys(),
            f"{repo}/{tag}: missing an existing runtime platform")
    existing = {(row["platform"], row["version"]): row for row in runtime}
    for platform, (_, version, _, url, size, digest) in assets.items():
        old = existing.get((platform, version))
        if old:
            require((old["release_tag"], old["url"], old["size"], old["sha256"]) == (tag, url, size, digest),
                    f"{repo}/{tag}/{platform}: published asset differs from catalog")
    if all((platform, asset[1]) in existing for platform, asset in assets.items()):
        print(f"{plugin}: {tag} already cataloged", flush=True)
        return []

    if not runtime and any(row.get("release_tag") == tag for row in legacy):
        print(f"{plugin}: {tag} remains in legacy catalog", flush=True)
        return []
    licenses = {row["license"] for row in runtime or legacy}
    if plugin == "crysirror-nightly" and not licenses:
        licenses.add("MPL-2.0")
    # A producer that started on ABI v4 has no historical license row.
    # Classify the authenticated release before attempting a legacy import.
    # The v3 path still checks the reviewed source, license and every ZIP.
    if not licenses and not legacy_only(assets):
        return []
    require(len(licenses) == 1, f"{repo}/{tag}: needs a reviewed catalog license")

    rows = verified_rows(repo, plugin, release, assets, next(iter(licenses)))
    if not rows:
        print(f"{plugin}: {tag} belongs to the ABI-v4 catalog", flush=True)
        return []
    if plugin == "crysirror-nightly":
        identity = rows[0]["identity"]
        adapter = identity["adapter"]
        require(adapter["branch"] == "nightly" and
                tag == f"nightly-{identity['release_sequence']}-{adapter['commit'][:12]}",
                f"{repo}/{tag}: unexpected nightly identity")
    if runtime:
        fork = "identity" in runtime[0]
        require(all(("identity" in row) == fork for row in runtime + rows),
                f"{repo}/{tag}: catalog identity format changed")
        if release_order(rows[0]) < max(map(release_order, runtime)):
            print(f"{plugin}: ignoring older release {tag}", flush=True)
            return []
    return [row for row in rows if (row["platform"], row["version"]) not in existing]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, required=True, help="shinki-metadata checkout")
    parser.add_argument("--corekit", type=Path, required=True, help="trusted pinned CoreKit checkout")
    args = parser.parse_args()
    sys.path.insert(0, str(args.corekit.resolve() / "tools" / "core-ci"))
    global MAX_ARCHIVE, MAX_MANIFEST, PLATFORMS, SCHEMA_V2, verify_standalone
    from stage_core import MAX_ARCHIVE, MAX_MANIFEST, PLATFORMS
    from core_runtime import SCHEMA_V2
    from verify_core_asset import verify_standalone

    engines = args.root / "engines"
    assignments = sorted((engines / "producers").glob("*.json"))
    require(assignments, "no producer assignments found")
    with ThreadPoolExecutor(max_workers=4) as workers:
        rows = [row for found in workers.map(partial(discover, engines), assignments) for row in found]
    for row in rows:
        path = engines / "runtime-cores" / row["plugin_id"] / row["platform"] / (row["version"] + ".json")
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("x", encoding="utf-8", newline="\n") as output:
            output.write(json.dumps(row, ensure_ascii=False, indent=2) + "\n")
        print(f"Added {row['plugin_id']} {row['release_tag']} {row['platform']}")
    print(f"{len(rows)} new runtime catalog records")


if __name__ == "__main__":
    if any(arg.split("=")[0] in {"--stage-v3", "--refresh-v3"} for arg in sys.argv[1:]):
        main_v3()
    else:
        main()
