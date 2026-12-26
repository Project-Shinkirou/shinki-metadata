"""Validate native-only patch references without fetching or executing content."""
from pathlib import Path
import json
import jsonschema
from catalog_v3 import patch_supplement, record

root = Path(__file__).resolve().parents[2]
rows = []
for path in sorted((root / "engines/catalog-v3").glob("*/*/*.json")):
    row = json.loads(path.read_bytes())
    record(row)
    repo = root / "engines/producers" / (path.parent.parent.name + ".json")
    if (path.relative_to(root / "engines/catalog-v3").parts !=
            (row["plugin_id"], row["platform"], row["version"] + ".json")
            or row["repo"] != json.loads(repo.read_bytes())["repo"]):
        raise ValueError(f"release assignment mismatch: {path}")
    rows.append(row)
catalog = patch_supplement(root, rows)
catalog["entries"].extend(json.loads(path.read_bytes())
                          for path in sorted((root / "patches/entries").glob("*.json")))
jsonschema.validate(catalog, json.loads((root / "schema/patches.v2.schema.json").read_bytes()))
print(f"Validated {len(catalog['entries'])} patch entries")
