## Unified runtime catalog

The v3 repository at /data/shinkiemu/v3/ uses the existing engines/producers
assignments. A producer opts into a browser build by tracking
.shinki/web-target.json. Its release plan includes an actual Rust target,
either wasm32-unknown-unknown or wasm32-unknown-emscripten. The Runner submits
a standalone ZIP and receipt to the same tagged release job as native targets.

Run the existing refresh-core-catalog.py with --refresh-v3, --root and
--corekit on the reviewed revisions. Only verified published stable Releases may
supply entries under engines/catalog-v3/<plugin>/<platform>/<version>.json.
Never promote an Actions archive. The --stage-v3 output directory contains the
core index, content-addressed Web mirrors and reviewed browser reports. The
portal joins this with the validated presets, compatibility data and patches.
The v2 generator continues to use its original verifier and skips joint tags.

The index envelope remains shinki.emu.metadata.index.v1. The cores.json schema
is shinki.emu.core_repository.v3. Each entry has platform, architecture,
variant, target, abi_layout and release. The nested release contains the
original package identity, runtime, tag, repo, URL, size, SHA-256 and ABI.
The browser variant requires layout 53484b4900040002. Native records carry
null for the browser layout. New versions append slots. To roll back, restore
the reviewed metadata revision and paired portal pin and reverify the original
assets by digest. The GitHub immutable flag is optional. Recheck release and asset IDs, tag, source commit, length and SHA-256 before staging. No ZIP belongs in this repository.

Native reports for v3-only releases use the v5 fields under
`compatibility/catalog-v3/<vid>/<rid>/<plugin>/<platform>-<arch>-<variant>.json`.
The version and target must match a verified release for the package ID or
one of its declared implementations. The intake tool checks this binding
against the reviewed catalog. Existing reports under `compatibility/entries`
keep their paths. The portal merges the two collections into v3.

Web compatibility uses the v5 report form with web, wasm32 and browser. The
notes field contains JSON with kind authorized-work, target, browser,
isolation and evidence. Reviewers must check authorization and evidence at
the referenced issue. A declaration alone cannot establish authorization.
Synthetic lifecycle results stay in test logs. Run python3 -B
.github/scripts/test_catalog_v3.py for offline selection and rollback tests.

During discovery, exact ABI v3 archive records from both earlier catalogs are excluded. For unmatched native releases, verify the GitHub size and digest before reading the ABI. Only an entirely ABI v3 release can be skipped. Mixed or unknown ABIs fail verification. This classification never admits a package.
