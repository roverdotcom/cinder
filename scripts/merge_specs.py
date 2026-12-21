"""Merge Cinder's v1 and v2 OpenAPI specs into one document for datamodel-codegen.

Cinder serves /api/v1/openapi.json and /api/v2/openapi.json separately. The SDK
generates one models module, so their schemas share a namespace:

- A name both specs define identically becomes one schema.
- A name they define differently keeps the v2 schema under the plain name and
  renames the v1 one with a ``V1`` suffix, the convention of the 0.3.x snapshot.
  References inside the v1 spec are rewritten to the new name.

Overrides in static/spec_overrides.json are applied last, for places where the
spec and the API disagree.
"""

import argparse
import json
from pathlib import Path

REF_PREFIX = "#/components/schemas/"


def _rewrite_refs(node, renames):
    if isinstance(node, dict):
        return {
            key: (
                REF_PREFIX + renames[value[len(REF_PREFIX) :]]
                if key == "$ref"
                and isinstance(value, str)
                and value.startswith(REF_PREFIX)
                and value[len(REF_PREFIX) :] in renames
                else _rewrite_refs(value, renames)
            )
            for key, value in node.items()
        }
    if isinstance(node, list):
        return [_rewrite_refs(item, renames) for item in node]
    return node


def merge(v1: dict, v2: dict) -> tuple[dict, dict[str, str]]:
    v1_schemas = v1["components"]["schemas"]
    v2_schemas = v2["components"]["schemas"]
    renames = {
        name: f"{name}V1"
        for name in v1_schemas
        if name in v2_schemas and v1_schemas[name] != v2_schemas[name]
    }
    clashes = [
        name for name in renames.values() if name in v1_schemas or name in v2_schemas
    ]
    if clashes:
        raise SystemExit(f"V1 suffix collides with an existing schema: {clashes}")
    v1 = _rewrite_refs(v1, renames)
    v1_schemas = {
        renames.get(name, name): schema
        for name, schema in v1["components"]["schemas"].items()
    }

    components = {}
    for doc in (v1, v2):
        for section, entries in doc["components"].items():
            components.setdefault(section, {}).update(entries)
    components["schemas"] = {**v1_schemas, **v2_schemas}

    overlap = sorted(set(v1["paths"]) & set(v2["paths"]))
    if overlap:
        raise SystemExit(f"Paths defined in both specs: {overlap}")

    merged = {
        "openapi": v2["openapi"],
        "info": {
            "title": "Cinder API (v1 + v2)",
            "version": f"v1 {v1['info']['version']}, v2 {v2['info']['version']}",
        },
        "paths": {**v1["paths"], **v2["paths"]},
        "components": components,
    }
    return merged, renames


def apply_overrides(spec: dict, overrides: dict) -> None:
    schemas = spec["components"]["schemas"]
    for name, change in overrides["schemas"].items():
        schema = schemas[name]
        for field in change.get("not_required", []):
            if field not in schema.get("required", []):
                raise SystemExit(
                    f"Override is stale: {name}.{field} is no longer required"
                )
            schema["required"].remove(field)
        for field, definition in change.get("add_properties", {}).items():
            schema["properties"].setdefault(field, definition)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("v1", type=Path)
    parser.add_argument("v2", type=Path)
    parser.add_argument("overrides", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()

    merged, renames = merge(
        json.loads(args.v1.read_text()), json.loads(args.v2.read_text())
    )
    apply_overrides(merged, json.loads(args.overrides.read_text()))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(merged, indent=2, ensure_ascii=False) + "\n")
    print(
        f"Merged {len(merged['components']['schemas'])} schemas; v1 renamed: {renames or 'none'}"
    )


if __name__ == "__main__":
    main()
