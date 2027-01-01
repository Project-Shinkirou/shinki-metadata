"""Project the registered releases into a target-aware, append-only catalog."""
import hashlib
import json
import re
import tomllib

SCHEMA = "shinki.emu.core_repository.v3"
LAYOUT = "53484b4900040002"
ABI = "shinki.emu.native.c.v4"
WEB = {"wasm32-unknown-unknown", "wasm32-unknown-emscripten"}


def encode(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).encode()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def archived_assets(release, assets, history, *, pre_runtime=False):
    """Only an exact historical match may be skipped before ABI-v4 verification."""
    if any(a["name"].endswith("-web-wasm32.zip") for a in release["assets"]):
        return False
    archived = {r["platform"]: r for r in history
                if r["abi"] == "shinki.emu.native.c.v3" and r["release_tag"] == release["tag_name"]}
    if not archived:
        return False
    if archived.keys() != assets.keys():
        raise ValueError("historical release target set changed")
    for platform, row in archived.items():
        target, version, _, url, size, digest = assets[platform]
        if (target, version, url, size, digest) != (
            target if pre_runtime and "runtime" not in row else row["runtime"]["target"],
            row["version"], row["url"], row["size"], row["sha256"]
        ):
            raise ValueError("historical asset changed")
    return True


# Review the host contract alongside each verified Web asset. No implicit legacy fallback.
WEB_PROFILES = {
    ("system3-sdl2", "tag-v1-9-0-e311e0297eefff02970460a41933d8181cfe470090d9097ec72f7c630ccec218", "84fb3c9600564170ad6c0c393d86c60b8742d6be27b519c901a3fe4f9f66fb1a"): "browser-portable-v1",
    ("ai5-sdl2", "branch-master-93f079b91ac8a509dd240c4962559189838fcba5e741fa6b407f91b67e32e88f", "a9f8b96f2480736aad9d7ae605e6ea1314f47fc58d69b9db2b91f1373be27bfb"): "browser-portable-v1",
    ("onscripter-yuri", "branch-master-dddb6b7ffac11d3bd4612627088da7c14d897a74995e8cb15d7fdbfe4f3b54d2", "fcaf1dfb86f1ea0acaf38df51422be025cdc3d45e1e5805f531010d48d223e4e"): "browser-portable-v1",
    ("sena-rs", "branch-main-7d87fef138cc53a542c1c477167921417aaa7071db824ceb44833b3718198927", "c706485c2318a3b3605f65a83dbdd18e1c080975a30c5929ae8b4ae0a49555f3"): "browser",
    ("shinki-emu-xsystem35", "branch-master-48bc077f3365ab08f8a132244adec38d12d5dbced5137b9077ab855e8f4dec3c", "e95903799f5643235d09590bcaa5e06beef7659dc6a091f7529c322403090c98"): "browser",
    ("rfvp", "branch-main-d1aa5c5628da9d03b044d40ea856d8748689c8be92f59f8bf9d3c42357b7c113", "8201cb66762c21060b0fb7163b9555a4a694105dca1fbb3881dff5c06b173b33"): "browser",
    ("siglus_rs", "branch-main-afc13316e812638901140f8556ce486a3768470bcbeb3a422b8678aea5378586", "f78362e5305e6dec80d6a85c547b89f4f7e7dba1dbec9cd3111d858641dc36c9"): "browser",
    ("yuka-rs", "branch-main-314f512d3a11240ade4843887323dd44fa461f98f39e87bca66554696e22beba", "70b5397b88250ebfb3ad97670d309506518c93219f20294b2bc85d5ba75377ec"): "browser",
    ("shinki.emu.aquaplus-sdat", "0.1.0", "7696c9f7ffc8683090896a8ab309d2b80f37d207984153132c72408795fb510c"): "browser-portable-v1",
    ("shinki.emu.musica", "0.1.2", "5645ede2cb56420c8d25d07bb4430e86d8ef9a36e8c050b4fca6f5474d29490b"): "browser-portable-v1",
    ("onscripter-yuri", "branch-master-533113ef115f6fa9738a3aaef0b2ecd9e45341414e00b9694d0f4c3eb79a1817", "6dabd175444028ff374652a1838817b006751f0b787fca16953965d3c1e160d2"): "browser-portable-v1",
    ("shinki.emu.ig-engine", "0.1.3", "a9b786cca5ec9849c1e85aa245bed03183bda2eedf151b220590e4dc4e1a1e93"): "browser-portable-v1",
    ("shinki.emu.flyingshine-dsf", "0.1.2", "8d9b684ba1dc25485488aef9db3046ee76e792b38ca4c26a5e3a4a9cfb347b73"): "browser-portable-v1",
    ("shinki.emu.kid-engine", "0.1.2", "e6eb2f159574843752989497dd1b5d8111c10a266897e36c18e042dd382fc6bb"): "browser-portable-v1",
    ("shinki.emu.hunex-ps", "0.1.2", "d9852d54df289fde2e0464cb0bf542e028da79444833bd4111f219d8ececf98b"): "browser-portable-v1",
    ("yuka-rs", "0.1.0", "e12ae25580b60ed74a7149ef73fdde6d37203666c32a1daab2dfb4a80753fb43"): "browser",
    ("shinki-emu-xsystem35", "0.1.0", "4b6879305936c8002b04cb129fb009471dd209ca5b80e4e7ee557b394420a5d3"): "browser",
    ("shinki.emu.lucifen", "0.1.12", "45c88a40e6aeaaa7d034558d2949299953edabe324b75a25162bf2df6b85bc51"): "browser",
    ("shinki.emu.cmvs", "0.1.2", "da7b46a8fb5bd93fd4e2547c3d491c9f90985b32696abbcf019962e077f25620"): "browser-portable-v1",
    ("shinki.emu.adv32", "0.1.10", "d26044779fa013dcbcdddca375336044e7e20f7ab02c0050afa2ef262bcbab14"): "browser-portable-v1",
    ("sgre-rs", "branch-master-fb7c478da12fd596592510b3769c8ea2d104611549b85d6135ceb67d8c00b0e5", "d9f5fc2288940f7c383ada7440e6244880cdac0c4c21a47f7fc3995c900ab5ff"): "browser",
    ("sgre-rs", "branch-master-7bd122d6da3d4b30c5b98d26473749d33420054ef19a677225fde76cb7e46d71", "81a52d39fe4a6de261b5f602d87b45a167949dc4330fe2b94e53f366ba507d96"): "browser",
    ("shinki.emu.lucifen", "0.1.11", "d2de6053beeaefe305a020c0ebdff5f877436d6243a8da59979eaf6fe9470eb6"): "browser",
    ("shinki.emu.adv32", "0.1.9", "20f61170826fcb7a0be3a3ee22839f8ab1e689f899316703de304951a64dffab"): "browser-portable-v1",
    ("shinki.emu.cmvs", "0.1.1", "3d7ea9a7072f0730fb717f8c66edf7fe9bfff8cfdb6aab5cdbd68cbf10c0790e"): "browser-portable-v1",
    ("ppsspp", "branch-master-f27066be6cbf0431115927c3a549677adf3c00439226bba5f6e4f390dca4c329", "224cbcac3fbd75a2f6b2e73edf0d2e4535bbf722a00f60d4d10b5456975657ab"): "browser-portable-v1",
    ("ppsspp", "branch-master-9a16f871f52d3c6a8deb75a1ce4f2cfd356c2c506d95d377cf9df85b078fd3e8", "22226b1e6484bef7e8de0c7eab53532bf478750063d98c0e8f07bea227cbd756"): "browser-portable-v1",
    ("ethornell-rs", "branch-main-12887dd35165af6c482ebb016b8f1233fd3831b3ed0f3ed8eef6001e71cfc3a2", "3fdf2889ed6d6e66aae72c3dc1b021d5b09250cb50c99a79bfa835c6707b0a01"): "browser",
    ("ethornell-rs", "branch-main-9c48e091ded7a2377cdc24934c064396ecfb1f2086364b898fae6ed10e44a4a9", "f0da78de571770a19bfa1451bf6ff96578963843bcb51ac0b671fc965fb46ee5"): "browser",
    ("NP2kai", "branch-wx-alpha-4a71423d9dc78ea29ad459c3a6f171f546c2129820d6436125a6ca1160daff5b", "7dd2289e5b42c846b87b2b873f9844de85d634d77b57a3c6efa2884c2072666f"): "browser",
    ("shinki.emu.lucifen", "0.1.10", "8b9bfff17e516e7b3f09f3e9b8cf3960c74a72e804fde2408e1ca52f0d297577"): "browser",
    ("shinki.emu.adv32", "0.1.11", "df46fd812d0df0ec71483324dfe82952b796d1e0e35f578e425ae6c5470edcec"): "browser-portable-v1",
    ("shinki.emu.aquaplus-sdat", "0.1.1", "93e0dda5987b09bc6121ca73baf9df296d55ea69a931e204cb15ed6f46bbfab9"): "browser-portable-v1",
    ("shinki.emu.cmvs", "0.1.3", "04076de3f5b087781f2ff24051f196665789b62dd258ae01fa468a45f274cba1"): "browser-portable-v1",
    ("shinki.emu.flyingshine-dsf", "0.1.3", "df117c779b7ab9eec69f159fa5838cc819bc3fc74de03570788dd5449c403450"): "browser-portable-v1",
    ("shinki.emu.hunex-ps", "0.1.3", "6e71be86d7a1e93fcb0c8ac0ff2a57b3938fba35578e50345614719af9950887"): "browser-portable-v1",
    ("shinki.emu.ig-engine", "0.1.4", "19030287b98cbfba91de8d4121dda51b6dfa9873b5b9f75143fd96f210130b66"): "browser-portable-v1",
    ("shinki.emu.kid-engine", "0.1.3", "9af2b63b03781ac1f76f216287ccb51e44961199bf46ca9b5165d1342f15f548"): "browser-portable-v1",
    ("shinki.emu.lucifen", "0.1.13", "5bc2633b95175ff117cb9a74445263590b58e48639375bd9f242b366c2f2aa7f"): "browser",
    ("shinki.emu.musica", "0.1.3", "02cf1beb6e68a41031bca50cc00c2d39edabc88d55cc612b2001686f6142b947"): "browser-portable-v1",
}


def record(row):
    platform, arch = row["platform"].split("-", 1)
    variant = "device" if platform == "android" else "desktop"
    if platform == "web":
        variant = WEB_PROFILES.get((row["plugin_id"], row["version"], row.get("sha256")))
        if variant not in ("browser", "browser-portable-v1"):
            raise ValueError("unreviewed Web host profile")
    target = row["runtime"]["target"]
    if row["abi"] != ABI or (target in WEB) != (platform == "web"):
        raise ValueError("incompatible release")
    return dict(platform=platform, architecture=arch, variant=variant, target=target,
                abi_layout=LAYOUT if platform == "web" else None, release=row)


def core_titles(engines, rows):
    def unique(pairs):
        if len(dict(pairs)) != len(pairs):
            raise ValueError("duplicate core title ID")
        return dict(pairs)
    titles = json.loads((engines / "core-titles.json").read_bytes(), object_pairs_hook=unique)
    if not isinstance(titles, dict) or not {r["plugin_id"] for r in rows} <= titles.keys():
        raise ValueError("missing core titles")
    for plugin, title in titles.items():
        if (not re.fullmatch(r"[A-Za-z0-9._-]{1,128}", plugin)
                or not isinstance(title, str) or not 1 <= len(title) <= 64
                or title.strip() != title or not title.isprintable()
                or (plugin.startswith("shinki.emu.") and not title.startswith("Shinki "))):
            raise ValueError(f"invalid core title for {plugin}")
    return encode(titles)


def game_configs(root, rows):
    """Publish only ordinary, reviewed configs for exact editions and known cores."""
    base = root / "resources"
    if base.is_symlink():
        raise ValueError("linked resources directory")
    plugins = {impl["plugin_id"] for row in rows for impl in row["runtime"].get("implementations", [])}
    files = {}
    for path in sorted(base.glob("*/*/*/config.toml")):
        vn, release, core, _ = path.relative_to(base).parts
        if (not re.fullmatch(r"v[0-9]{1,63}", vn)
                or not re.fullmatch(r"r[0-9]{1,63}", release)
                or not re.fullmatch(r"[A-Za-z0-9._-]{1,128}", core)
                or ".." in core or core not in plugins
                or any(x.is_symlink() for x in (path, *path.parents[:3]))
                or not path.is_file() or not 0 < path.stat().st_size <= 1024 * 1024):
            raise ValueError(f"invalid game config: {path}")
        content = path.read_bytes()
        if not tomllib.loads(content.decode("utf-8")):
            raise ValueError(f"empty game config: {path}")
        files[path.relative_to(root).as_posix()] = content
    return files


def snapshot(rows, commit, titles=None, configs=None):
    entries = []
    slots = set()
    identities = {}
    for row in rows:
        item = record(row)
        key = row["plugin_id"], row["version"]
        slot = (*key, row["platform"])
        identity = (row.get("repo"), row["release_tag"], row.get("identity"))
        if slot in slots or identities.setdefault(key, identity) != identity:
            raise ValueError("duplicate slot or conflicting release identity")
        slots.add(slot)
        entries.append(item)
    data = encode(dict(schema=SCHEMA, entries=sorted(entries, key=encode)))
    files = [dict(path="cores.json", size=len(data), sha256=sha(data))]
    if titles is not None:
        files.append(dict(path="core-titles.json", size=len(titles), sha256=sha(titles)))
    for name, content in sorted((configs or {}).items()):
        files.append(dict(path=name, size=len(content), sha256=sha(content)))
    index = encode(dict(schema="shinki.emu.metadata.index.v1", source_commit=commit,
                        generated_at_unix_ms=0, files=files))
    return data, index


def patch_supplement(root, rows):
    """V3-only implementations must not enter the frozen v1/v2 snapshots."""
    plugins = {impl["plugin_id"] for row in rows for impl in row["runtime"].get("implementations", [])}
    entries = []
    for path in sorted((root / "patches/catalog-v3").glob("*.json")):
        entry = json.loads(path.read_bytes())
        if (path.is_symlink() or path.stem != entry["id"]
                or (root / "patches/entries" / path.name).exists()
                or not entry["emulators"] or not set(entry["emulators"]) <= plugins
                or entry["recipe"]["script"] != path.stem + ".luau"):
            raise ValueError(f"invalid v3 patch reference: {path}")
        script = root / "patches" / entry["recipe"]["script"]
        if script.is_symlink() or not script.is_file():
            raise ValueError(f"missing v3 recipe: {path}")
        entries.append(entry)
    return {"schema": "shinki.emu.patches.v2", "entries": entries}


def stage(root, output, commit, platforms, verify_release):
    """Recheck every selected release against its public tag before publishing."""
    engines = root / "engines"
    rows = []
    selected = {}
    for path in sorted((engines / "catalog-v3").glob("*/*/*.json")):
        row = json.loads(path.read_bytes())
        plugin, platform, version = path.parent.parent.name, path.parent.name, path.stem
        assigned = json.loads((engines / "producers" / (plugin + ".json")).read_bytes())["repo"]
        # Reject misplaced ABI-v3 records before any network access or mirror write.
        record(row)
        target = row["runtime"]["target"]
        if (plugin, platform, version, assigned, platforms[target]) != (
            row["plugin_id"], row["platform"], row["version"], row["repo"], platform
        ):
            raise ValueError("release assignment mismatch")
        selected.setdefault((plugin, assigned, row["release_tag"]), []).append(row)
        rows.append(row)
    if not rows or not re.fullmatch("[a-f0-9]{40}", commit):
        raise ValueError("empty catalog or invalid source")
    titles = core_titles(engines, rows)
    for key, group in selected.items():
        if sorted(group, key=encode) != sorted(verify_release(*key), key=encode):
            raise ValueError("release differs from public assets")
    reports = []
    # Native cores first released on v3 have no entry in the archived v2 inventory.
    native = root / "compatibility/catalog-v3"
    slots = {(r["plugin_id"], r["version"], r["platform"]) for r in rows}
    slots.update((impl["plugin_id"], r["version"], r["platform"])
                 for r in rows for impl in r["runtime"].get("implementations", []))
    paths = sorted(native.glob("*/*/*/*.json"))
    if paths:
        schema = json.loads((root / "schema/compatibility.v5.schema.json").read_bytes())
        statuses = schema["$defs"]["CompatibilityStatus"]["enum"]
    for path in paths:
        entry = json.loads(path.read_bytes())
        entry.pop("recommended", None)
        platform = entry["platform"]
        target = f'{platform}-{entry["architecture"]}'
        variant = "device" if platform == "android" else "desktop"
        key = (entry["vn_id"], entry["release_id"], entry["emulator"], f"{target}-{variant}.json")
        if (platform == "web" or entry["variant"] != variant or path.relative_to(native).parts != key
                or entry["status"] not in statuses
                or not re.fullmatch(r"v[1-9][0-9]*", entry["vn_id"])
                or not re.fullmatch(r"r[1-9][0-9]*", entry["release_id"])
                or (entry["emulator"], entry["emulator_version"], target) not in slots):
            raise ValueError(f"native report does not match a published release: {path}")
        reports.append(entry)
    for path in sorted((root / "compatibility/entries").glob("*/*/*/web-wasm32-browser.json")):
        entry = json.loads(path.read_bytes())
        entry.pop("recommended", None)
        if entry["platform"] != "web" or json.loads(entry["notes"])["kind"] != "authorized-work":
            raise ValueError("expected reviewed work evidence")
        if not any(r["platform"] == "web-wasm32" and r["plugin_id"] == entry["emulator"]
                   and r["version"] == entry["emulator_version"] and
                   r["runtime"]["target"] == json.loads(entry["notes"])["target"] for r in rows):
            raise ValueError("report does not match a published Web release")
        reports.append(entry)
    patches = patch_supplement(root, rows)
    configs = game_configs(root, rows)
    data, index = snapshot(rows, commit, titles, configs)
    output.mkdir(parents=True, exist_ok=True)
    (output / "patches-v2.json").write_bytes(encode(patches))
    (output / "compatibility-v5.json").write_bytes(encode(dict(
        schema="shinki.emu.compatibility.v5", generated_at_unix_ms=0, entries=reports)))
    folder = output / "snapshots" / sha(index)
    folder.mkdir(parents=True, exist_ok=True)
    for name, content in (("cores.json", data), ("core-titles.json", titles), ("index.json", index), *configs.items()):
        path = folder / name
        path.parent.mkdir(parents=True, exist_ok=True)
        (output / name).parent.mkdir(parents=True, exist_ok=True)
        if path.exists() and path.read_bytes() != content:
            raise ValueError("snapshot collision")
        path.write_bytes(content)
        (output / name).write_bytes(content)


if __name__ == "__main__":
    from pathlib import Path

    engines = Path("engines")
    core_titles(engines, (json.loads(path.read_bytes())
                          for path in (engines / "catalog-v3").glob("*/*/*.json")))
