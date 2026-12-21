"""Project the registered releases into a target-aware, append-only catalog."""
import hashlib
import json
from pathlib import Path
import re

SCHEMA = "shinki.emu.core_repository.v3"
LAYOUT = "53484b4900040001"
ABI = "shinki.emu.native.c.v4"
WEB = {"wasm32-unknown-unknown", "wasm32-unknown-emscripten"}


def encode(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).encode()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def record(row):
    platform, arch = row["platform"].split("-", 1)
    variant = {"android": "device", "web": "browser"}.get(platform, "desktop")
    target = row["runtime"]["target"]
    if row["abi"] != ABI or (target in WEB) != (platform == "web"):
        raise ValueError("incompatible release")
    return dict(platform=platform, architecture=arch, variant=variant, target=target,
                abi_layout=LAYOUT if platform == "web" else None, release=row)


def snapshot(rows, commit):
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
    index = encode(dict(schema="shinki.emu.metadata.index.v1", source_commit=commit,
                        generated_at_unix_ms=0, files=[dict(path="cores.json", size=len(data), sha256=sha(data))]))
    return data, index


def stage(root, output, commit, platforms, verify_release):
    """Recheck every selected release against its public tag before publishing."""
    engines = root / "engines"
    rows = []
    selected = {}
    for path in sorted((engines / "catalog-v3").glob("*/*/*.json")):
        row = json.loads(path.read_bytes())
        plugin, platform, version = path.parent.parent.name, path.parent.name, path.stem
        assigned = json.loads((engines / "producers" / (plugin + ".json")).read_bytes())["repo"]
        target = row["runtime"]["target"]
        if (plugin, platform, version, assigned, platforms[target]) != (
            row["plugin_id"], row["platform"], row["version"], row["repo"], platform
        ):
            raise ValueError("release assignment mismatch")
        selected.setdefault((plugin, assigned, row["release_tag"]), []).append(row)
        rows.append(row)
    if not rows or not re.fullmatch("[a-f0-9]{40}", commit):
        raise ValueError("empty catalog or invalid source")
    for key, group in selected.items():
        if sorted(group, key=encode) != sorted(verify_release(*key), key=encode):
            raise ValueError("release differs from public assets")
    reports = []
    for path in sorted((root / "compatibility/entries").glob("*/*/*/web-wasm32-browser.json")):
        entry = json.loads(path.read_bytes())
        if entry["platform"] != "web" or json.loads(entry["notes"])["kind"] != "authorized-work":
            raise ValueError("expected reviewed work evidence")
        if not any(r["platform"] == "web-wasm32" and r["plugin_id"] == entry["emulator"]
                   and r["version"] == entry["emulator_version"] and
                   r["runtime"]["target"] == json.loads(entry["notes"])["target"] for r in rows):
            raise ValueError("report does not match a published Web release")
        reports.append(entry)
    data, index = snapshot(rows, commit)
    output.mkdir(parents=True, exist_ok=True)
    (output / "compatibility-v5.json").write_bytes(encode(dict(
        schema="shinki.emu.compatibility.v5", generated_at_unix_ms=0, entries=reports)))
    folder = output / "snapshots" / sha(index)
    folder.mkdir(parents=True, exist_ok=True)
    for name, content in (("cores.json", data), ("index.json", index)):
        path = folder / name
        if path.exists() and path.read_bytes() != content:
            raise ValueError("snapshot collision")
        path.write_bytes(content)
        (output / name).write_bytes(content)
