# ShinkiEMU Metadata

`Project-Shinkirou/shinki-metadata` is the source of the public ShinkiEMU snapshots at [`/data/shinkiemu/v1/`](https://project-shinkirou.github.io/data/shinkiemu/v1/) and [`/data/shinkiemu/v2/`](https://project-shinkirou.github.io/data/shinkiemu/v2/).

- **License**: Metadata entries are **CC0-1.0**; Luau patch recipes are **MIT OR Apache-2.0** (see [LICENSE](LICENSE)).
- **No game assets**: This repository never hosts game scripts, decrypted keys, commercial fonts, or fan-translation payloads.

## Directory Layout

| Path | Purpose |
| --- | --- |
| `compatibility/entries/<vid>/<rid>/<core>/<platform>-<arch>-<variant>.json` | Per-release playtest compatibility reports |
| `engines/cores/<core>/<platform>/<version>.json` | Published native core releases for the v1 snapshot |
| `engines/runtime-cores/<core>/<platform>/<version>.json` | Self-describing native core releases for the v2 snapshot |
| `engines/producers/<core>.json` | Reviewed official repository for each v2 package ID |
| `engines/presets/<vid>/<rid>/<core>.json` | Optional per-release core presets |
| `patches/entries/<id>.json` | Release-bound Luau patch catalog entries (`shinki.emu.patches.v2`) |
| `patches/<id>.luau` & `patches/common/*.luau` | Reviewed Luau patch recipes and shared helper modules |
| `legacy/` | Frozen v1 patch catalog retained for older Manager releases |

## Tooling (`xtask metadata`)

Validation and snapshot builds live in [Project-Shinkirou/ShinkiEMU](https://github.com/Project-Shinkirou/ShinkiEMU):

```sh
# Export JSON schemas from the Rust DTOs
cargo xtask metadata schema --out <shinki-metadata>/schema

# Validate schemas, keyed paths, references, and size limits
cargo xtask metadata validate --root <shinki-metadata>

# Build a deterministic public snapshot with SHA-256 index
cargo xtask metadata build --root <shinki-metadata> --out <new-dir>
cargo xtask metadata build-runtime --root <shinki-metadata> --out <another-new-dir>
```

Intake accepts historical IDs from the [official build inventory](https://github.com/Project-Shinkirou/ShinkiEMU/blob/main/build/cores.toml) and IDs declared in verified official runtime release records. Generated snapshots are build outputs, not source files.

## Core Catalog Versioning

- **`cores-v3.json`**: Includes both dedicated per-core repository releases and immutable legacy monorepo releases. Emitted automatically whenever a separate-repository release is present.
- **`cores-v2.json` / `cores.json`**: Kept monorepo-only (v1 without typed identities) so older Managers remain compatible.
- **Repository binding**: Each separate core release URL—and its upstream adapter repository when present—must point to the exact `Project-Shinkirou` repository designated for that `plugin_id`. Published tags, asset URLs, and hashes must remain immutable.
- **v2 snapshot**: `cores.json` uses `shinki.emu.core_repository.v2` and includes only v2 packages. A maintainer must review producer assignments separately from release submissions. The release branch may add package records, not assign or change an owner.

## Luau Patch Recipes (`patches.v2`)

### Release Binding & Safety Guarantees

- **Strict release matching**: Every catalog entry declares concrete VNDB `releases` (`vn_id`, `release_id`, localized title, edition, optional game version, and non-empty `{path, size, sha256}` source fingerprints). Manager verifies an exact match before creating any writable transaction state.
- **Safe output modes**: All recipes support both **new-directory output** (default; leaves original files untouched and skips saves) and **in-place overwrite** (transactional `.shinki/backup` rollback on failure).
- **Resource-only rule**: Recipes adapt resources and configuration profiles—never executable code. Any output EXE must be byte-identical to its source file.
- **Local recipes**: Unreviewed local `.luau` scripts and ZIP packages (`patch.luau` at root, modules via `ctx.load`, read-only assets via `ctx.open("package", path)`) run in the same sandbox and may optionally include a `<script-stem>.patch.json` sidecar.
- **Windows note**: Output and transaction folders inherit parent directory permissions; run patches in trusted directories.

### Sandbox APIs (`ctx.download` & `ctx.transform`)

- **`ctx.download(url, sha256, size)`**: Allows HTTPS downloads without credentials (1 B to 1 GiB) with mandatory SHA-256 verification, cached under `.shinki/patch`. Catalog recipes may download only exact `{url, sha256, size}` triples declared in `downloads`.
- **`ctx.transform(operation, input, args)`**: Runs a single native-format conversion inside the active core (operation token ≤ 64 B ASCII, input/output ≤ 64 MiB, JSON `args` ≤ 1 MiB) without exposing paths or sessions. Missing cores or unsupported operations roll back cleanly.
- **`ctx.check` / `ctx.fail` / `error`**: Abort and roll back the transaction while reporting diagnostics to Manager. No shell execution, ambient filesystem access, or arbitrary networking is exposed.

Example native transform inside a local `apply` function:

```lua
local script = ctx.open("source", "expanded.sc")
local table_file = ctx.open("patch", "translations.json")
local translations = ctx.json.decode(buffer.tostring(table_file:read(0, table_file:size())))
local localized = ctx.transform("localize-script-v1", script:read(0, script:size()), {
    encoding = "gbk",
    translation_table = translations,
})
local output = ctx.create("localized.sc")
output:write(0, localized)
output:close()
return { plugin_id = "shinki.emu.musica", configuration = {} }
```

## Catalog Recipe Notes

### Leaf (`whitealbum2-Android`)

Maintained in [Project-Shinkirou/shinki-leaf](https://github.com/Project-Shinkirou/shinki-leaf).

- [`patches/leaf-special-contents-cn.luau`](patches/leaf-special-contents-cn.luau) ([entry](patches/entries/leaf-special-contents-cn.json)) adapts the *WHITE ALBUM2 EXTENDED EDITION* Special Contents bonus disc (`v16493` / `r54856`).
- Provide the game folder as `--source` and the folder containing your local `script_cn.pak`, `gcn.pak`, and `fon.pak` as `--patch`. The recipe verifies archives by SHA-256, preserves original base assets, excludes Windows launchers/saves in new-directory mode, and launches directly at scene 4000 (the native title screen requires a graphic absent from both UI banks).
- Does not apply to *WHITE ALBUM: Memories like Falling Snow* (different PCK format; has an [official Traditional Chinese release](https://store.steampowered.com/app/2432110/WHITE_ALBUM_Memories_like_Falling_Snow/)).

```sh
shinki-emu-manager patch apply \
  --script patches/leaf-special-contents-cn.luau \
  --source "$GAME" --patch "$CHINESE_RESOURCES" --output "$NEW_DIRECTORY"
```

### Ethornell / BGI (`ethornell-rs`)

Requires [Ethornell core `0.1.0-shinki-7`](https://github.com/Project-Shinkirou/ethornell-rs/releases/tag/0.1.0-shinki-7) or newer. Each recipe fetches Noto Sans SC from its pinned upstream commit.

| Recipe | Base Release | Local Translation Input |
| --- | --- | --- |
| [H2O – Footprints in the Sand](patches/entries/h2o-footprints-zh-cn.json) | [Japanese Windows DVD](https://vndb.org/r1006) | `syschn.arc`, `prgchn.arc`, `data060.arc`, `grpchn.arc` (plus `OP_CHN.mfl` if present) |
| [Sakura no Uta](patches/entries/sakura-no-uta-zh-cn.json) | [Japanese Windows DVD 1.01](https://vndb.org/r10022) | Folder containing BGIKit `Script` and `Script.JP` directories |
| [Wonderful Everyday Full Voice HD](patches/entries/subarashiki-hibi-hd-zh-cn.json) | [Japanese Windows Full Voice HD DVD](https://vndb.org/r56597) | Folder containing `BGI_patch.exe` (read as a resource carrier only) |

### CrySirror QLIE (`crysirror-qlie`)

- [`patches/qlie-silvana-cn.luau`](patches/qlie-silvana-cn.luau) ([entry](patches/entries/qlie-silvana-cn.json)) adapts six *Tsuki ni Yorisou Otome no Sahou* / *Otome Riron* Simplified Chinese releases by reading localization resources from the installed Silvana translation launcher and emitting a native QLIE FilePack overlay. Keep both the original `GameData/*.pack` archives and the local Chinese launcher in the source directory.

### RFVP (`rfvp`)

- **Sakura Moyu v2** ([entry](patches/entries/fvp-sakura-cn.json)): Writes native GBK HCB scripts with `font_path = "font/HanaMinA.ttf"` (`required_capabilities = 192`), covering all 3,801 non-whitespace characters in the pinned translation while preserving ASS subtitle fonts. Earlier v1 outputs using `translation_table` cannot be upgraded in place; reapply v2 to the original game and patch into a fresh directory.

### Retired & Legacy Entries

- `musica-eden-cn`, `musica-ef-first-cn`, `musica-perseus-cn`, `musica-yorino-cn`, and experimental Lucifen/Yorino scripts were retired from `patches-v2.json` after multi-file host bindings were removed in favor of the single-buffer `ctx.transform` ABI.
- Legacy `patches.json` (`patches.v1`) and `patches/catalog.json` remain frozen under `legacy/` for older Managers; current Managers read only `patches-v2.json`.

## Contributing

- **Compatibility reports & Luau patches**: Submit via the [Compatibility Report](https://github.com/Project-Shinkirou/shinki-metadata/issues/new?template=compatibility.yml) or [Luau Patch Submission](https://github.com/Project-Shinkirou/shinki-metadata/issues/new?template=patch.yml) issue forms in this repository. Intake validates fields and compiles Luau syntax without executing scripts, then opens a maintainer-reviewed PR.
- **Manager / core bugs & feature requests**: Open an issue in [Project-Shinkirou/ShinkiEMU](https://github.com/Project-Shinkirou/ShinkiEMU/issues/new/choose).

## Automatic runtime catalog updates

[Refresh runtime core catalog](.github/workflows/refresh-core-catalog.yml) checks the
registered repositories in `engines/producers/` daily at 21:13 UTC and can also run
manually from Actions. It considers published releases, including prereleases for
Shinki CMVS and Musica. iOS and OpenHarmony packages are signed-host build inputs
and stay outside the downloadable catalog.

The refresh uses the public release asset size and SHA-256, checks each new ZIP
with pinned CoreKit tooling, and compares its runtime manifest with the producer
file at the resolved release tag. It keeps existing records intact and opens one
validated review PR at a time. The repository must allow Actions to create pull
requests. Merging the PR updates the metadata revision picked up by the portal's
existing deployment workflow.

## Unified runtime catalog

The v3 repository at /data/shinkiemu/v3/ uses the existing engines/producers
assignments. A producer opts into a browser build by tracking
.shinki/web-target.json. Its release plan includes an actual Rust target,
either wasm32-unknown-unknown or wasm32-unknown-emscripten. The Runner submits
a standalone ZIP and receipt to the same tagged release job as native targets.

Run the existing refresh-core-catalog.py with --refresh-v3, --root and
--corekit on the reviewed revisions. Only immutable published Releases may
supply entries under engines/catalog-v3/<plugin>/<platform>/<version>.json.
Never promote an Actions archive. The --stage-v3 output directory contains the
core index, content-addressed Web mirrors and reviewed browser reports. The
portal joins this with the validated presets, compatibility data and patches.
The v2 generator continues to use its original verifier and skips joint tags.

The index envelope remains shinki.emu.metadata.index.v1. The cores.json schema
is shinki.emu.core_repository.v3. Each entry has platform, architecture,
variant, target, abi_layout and release. The nested release contains the
original package identity, runtime, tag, repo, URL, size, SHA-256 and ABI.
The browser variant requires layout 53484b4900040001. Native records carry
null for the browser layout. New versions append slots. To roll back, restore
the reviewed metadata revision and paired portal pin and reverify the original
immutable assets. No ZIP belongs in this repository.

Web compatibility uses the v5 report form with web, wasm32 and browser. The
notes field contains JSON with kind authorized-work, target, browser,
isolation and evidence. Reviewers must check authorization and evidence at
the referenced issue. A declaration alone cannot establish authorization.
Synthetic lifecycle results stay in test logs. Run python3 -B
.github/scripts/test_catalog_v3.py for offline selection and rollback tests.
