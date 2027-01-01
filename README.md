# ShinkiEMU Metadata

`Project-Shinkirou/shinki-metadata` is the source of the public ShinkiEMU snapshots at [`/data/shinkiemu/v1/`](https://project-shinkirou.github.io/data/shinkiemu/v1/) and [`/data/shinkiemu/v2/`](https://project-shinkirou.github.io/data/shinkiemu/v2/).

- **License**: Metadata entries and engine resource files are **CC0-1.0**; Luau patch recipes are **MIT OR Apache-2.0** (see [LICENSE](LICENSE)).
- **No game assets**: This repository never hosts commercial game scripts, commercial fonts, or fan-translation payloads. Per-release engine resources such as `key.toml` and `config.toml` are stored under `resources/`.

The v3 snapshot includes only reviewed, non-empty UTF-8 `resources/<vid>/<rid>/<core>/config.toml` files for published logical cores (up to 1 MiB each). The indexed path, size and SHA-256 bind each file to its snapshot. Other files in these directories are never included by this rule. The Manager offers the configuration for the exact linked VNDB work, release and selected core. It leaves existing configurations intact.

## Directory Layout

| Path | Purpose |
| --- | --- |
| `compatibility/entries/<vid>/<rid>/<core>/<platform>-<arch>-<variant>.json` | Per-release playtest compatibility reports |
| `engines/cores/<core>/<platform>/<version>.json` | Published native core releases for the v1 snapshot |
| `engines/runtime-cores/<core>/<platform>/<version>.json` | Self-describing native core releases for the v2 snapshot |
| `engines/core-titles.json` | Official package and candidate names keyed by package ID. Use Shinki + engine name for first-party cores and the reviewed project title for forks. Edit only this map to rename a core. |
| `engines/producers/<core>.json` | Reviewed official repository for each v2 package ID |
| `engines/presets/<vid>/<rid>/<core>.json` | Standalone presets for existing records |
| `resources/<vid>/<rid>/<core>/` | Per-release engine resource files such as `key.toml` and `config.toml` |
| `patches/catalog-v3/<id>.json` | Recipes for logical implementations first registered in v3. The Luau files remain under `patches/`. |
| `patches/entries/<id>.json` | Release-bound Luau patch catalog entries (`shinki.emu.patches.v2`) |
| `patches/<id>.luau` & `patches/common/*.luau` | Reviewed Luau patch recipes and shared helper modules |
| `legacy/` | Frozen v1 patch catalog retained for older Manager releases |

A compatibility report can include an optional `recommended` object with a short `summary`, a `configuration` map of core option IDs to string values, and an optional `touch` layout. The recommendation inherits the work, release and core IDs from the report. Submit at most one recommendation for that combination. Use an empty configuration map for a touch-only recommendation.

A touch layout includes a `landscape` array and an optional `portrait` array. Each button declares `command`, normalized `x` and `y` from 0 to 1, `size` from 40 to 128 logical pixels, and `opacity` from 0.1 to 1. An omitted portrait layout uses the landscape layout. In Manager, applying the recommendation replaces the listed core settings and the game's touch layout. Record which configurations and devices the report actually tested.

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

### Local Chinese editions

Use a **new directory** for these recipes. Keep the original installation, saves and downloaded patch together until you have checked the output. A conversion receipt verifies the file transaction. A compatible core and its own edition support are still required.

| Recipe | Required local input | Coverage |
|---|---|---|
| [eden*](patches/entries/musica-eden-cn.json), [ef first](patches/entries/musica-ef-first-cn.json) | Installed translated Windows edition, native Musica profile and matching name DLL | Chinese name table, original title menu, New Game and Load. Requires a core with `localization_file`. |
| [Yorino](patches/entries/musica-yorino-cn.json) | Installed Chinese PAZ banks, ACR data and native profile | Native title, script names, background overrides and original Chinese text. Some effects cannot be written to a native slot. |
| [Natsuzora no Perseus](patches/entries/musica-perseus-cn.json) | Original game and a **previously converted v1 directory** with its receipt | Imports the plain localized files. The original launcher and MYS alone are insufficient. |
| [Sakura no Toki](patches/entries/artemis-sakura-no-toki-cn.json) | Installed Chinese edition with PFS parts 021, 022 and 030 | Localized title and introductory scene verified. |
| [DC4](patches/entries/adv32-dc4-cn.json) | Japanese package and extracted DC4CNPATCH03 folder containing `patch/_dc4cn` | 478 scenarios, 25 interface images and local font mapping. The original optical volume check remains in effect. |
| [White Album 2](patches/entries/leaf-wa2-cn.json) | IC + CC edition and installed CK-GAL banks | Selects the main game's script and graphics banks. See below for the bonus disc. |
| [Hapymaher](patches/entries/cmvs-hapymaher-cn.json), [Fragmentation Dream](patches/entries/cmvs-hapymaher-fd-cn.json) | Installed MAI translation, including `mai/sc` and `mai/pic` | CMVS scenario images and PNG interface overrides. Requires the corresponding CrySirror revision. |
| [Amatsutsumi](patches/entries/cmvs-amatsutsumi-cn.json) | Installed edition with `Pk` | PNG and movie resources. Exported scripts are kept separate because the current core cannot load them. |
| [Forest](patches/entries/rscript-forest-cn.json) | Chinese 1.1 installation | Resource conversion only. The current player rejects engine 1.6.1.7. |
| [CARNIVAL](patches/entries/flyingshine-carnival-cn.json), [CROSS†CHANNEL](patches/entries/will-cross-channel-cn.json) | Installed Chinese assets | Chinese opening dialogue verified for CARNIVAL. CROSS†CHANNEL supplies UI archives only. WSC playback is not supported by the tested WillPlus core. |
| [FLOWERS Spring](patches/entries/ig-flowers-spring-cn.json), [Kara no Shoujo](patches/entries/ig-kara-no-shojo-cn.json) | Installed Chinese assets | IGA export or loose UI and opening resources. Dialogue replacement has not been established. |
| [Muramasa](patches/entries/n2-muramasa-cn.json), [Janen Hen](patches/entries/n2-muramasa-ad-cn.json) | Matching local NPA banks | Stages existing archives. The installations tested lack the additional private data required by the player. |
| [CHAOS;CHILD](patches/entries/mages-chaos-child-movies-cn.json) | Steam edition and extracted MOVIE.zip with its USRDIR directory | Movie overlay only. The patch does not install the separate text launcher. |


### Leaf (`whitealbum2-Android`)

Maintained in [Project-Shinkirou/whitealbum2-Android](https://github.com/Project-Shinkirou/whitealbum2-Android).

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

### FVP

- [Sakura Moyu v3](patches/entries/fvp-sakura-cn.json) writes native GBK HCB scripts and sets `font_path = "font/HanaMinA.ttf"`. RFVP and CrySirror FVP can open the converted data. The font covers all 3,801 non-whitespace characters in the pinned translation. The recipe retains ASS subtitle fonts, but CrySirror does not read the external subtitle map.
- Managers with family-based patch selection accept existing v2 outputs without reconversion. For v1 outputs using `translation_table`, apply v3 to the original game and patch in a fresh directory.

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
