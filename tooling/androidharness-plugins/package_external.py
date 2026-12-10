#!/usr/bin/env python3
"""Validate and package ONLY the three new external-source plugin bundles.

Deliberately separate from package.py so the four existing plugins and their
archives are never rebuilt by this pass.

For each bundle it:
  1. reuses package.py's validation (schema keys, referenced paths, skill
     frontmatter, archive-root plugin.json, byte parity),
  2. additionally verifies the provider project-root variable is declared INSIDE
     the MCP server declaration (never at top level) with a string value,
  3. verifies the skill-only bundle has no "mcp" block,
  4. builds exports/<name>.zip and prints size + SHA-256.

Usage: python3 package_external.py
"""
import hashlib
import json
import os
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import package as base  # reuse validate()/package() unchanged

BUNDLES = [
    "himesh-quaternius-assets",
    "himesh-sonniss-audio",
    "himesh-external-asset-skills",
]

EXPECTED_ROOT_ENV = {
    "himesh-quaternius-assets": "QUATERNIUS_PROJECT_ROOT",
    "himesh-sonniss-audio": "SONNISS_PROJECT_ROOT",
}

SKILL_ONLY = "himesh-external-asset-skills"

PROJECT_PATH = "/storage/emulated/0/documents/HimeshLara_Offline3D_Godot"

# Keys the official harness.schema.json permits on an MCP server declaration.
MCP_KEYS = {"type", "command", "args", "env", "enabled", "url", "headers"}


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def env_checks(bundle):
    """Return a list of problems about the provider env declaration."""
    problems = []
    bdir = os.path.join(HERE, bundle)
    with open(os.path.join(bdir, "plugin.json"), encoding="utf-8") as f:
        man = json.load(f)

    if bundle == SKILL_ONLY:
        if "mcp" in man:
            problems.append("skill-only bundle must not declare an 'mcp' block")
        if "env" in man:
            problems.append("skill-only bundle must not declare a top-level 'env'")
        return problems

    if "env" in man:
        problems.append("top-level 'env' is not allowed; it belongs inside the MCP server declaration")

    mcp = man.get("mcp") or {}
    if len(mcp) != 1:
        problems.append(f"expected exactly one MCP server, found {len(mcp)}")
        return problems

    server, cfg = next(iter(mcp.items()))
    extra = set(cfg) - MCP_KEYS
    if extra:
        problems.append("unsupported MCP server keys: " + ", ".join(sorted(extra)))

    env = cfg.get("env")
    if not isinstance(env, dict):
        problems.append(f"mcp {server}: missing 'env' object")
        return problems

    want = EXPECTED_ROOT_ENV[bundle]
    if list(env.keys()) != [want]:
        problems.append(f"mcp {server}: expected exactly {{{want}}}, found {sorted(env.keys())}")
    if env.get(want) != PROJECT_PATH:
        problems.append(f"mcp {server}: {want} is not the exact project path ({env.get(want)!r})")
    for k, v in env.items():
        if not isinstance(v, str):
            problems.append(f"mcp {server}: env {k} must be a string")

    if cfg.get("type") != "local":
        problems.append(f"mcp {server}: type must be 'local'")
    if cfg.get("command") != ["node", "{plugin:root}/server.js"]:
        problems.append(f"mcp {server}: command must be exactly ['node','{{plugin:root}}/server.js']")
    if cfg.get("enabled") is not True:
        problems.append(f"mcp {server}: enabled must be true")

    return problems


def main():
    total = 0
    out = []

    for b in BUNDLES:
        v = base.validate(b)
        p = base.package(b)
        problems = list(v["problems"]) + list(p["problems"]) + env_checks(b)
        total += len(problems)

        print(f"\n=== {b} ===")
        print(f"  name={v.get('name')} version={v.get('version')} format={v.get('format')} "
              f"mcp={'yes' if v.get('has_mcp') else 'no'}")
        if v.get("skills"):
            print(f"  skills ({len(v['skills'])}): " + ", ".join(v["skills"]))
        print(f"  zip: {p['bytes']} bytes  entries={p['entries']}")
        print(f"  sha256: {p['sha256']}")
        print(f"  files: {', '.join(p['file_list'])}")
        if problems:
            print("  PROBLEMS:")
            for prob in problems:
                print(f"    ! {prob}")
        else:
            print("  VALIDATION: OK (schema keys, paths, skill frontmatter, archive root, "
                  "byte parity, provider env inside mcp)")

        out.append({
            "bundle": b,
            "name": v.get("name"),
            "version": v.get("version"),
            "has_mcp": v.get("has_mcp", False),
            "skills": v.get("skills", []),
            "zip": p["zip"],
            "bytes": p["bytes"],
            "entries": p["entries"],
            "sha256": p["sha256"],
            "file_list": p["file_list"],
            "problems": problems,
        })

    print(f"\nTOTAL PROBLEMS: {total}")
    with open(os.path.join(HERE, "package-external-results.json"), "w", encoding="utf-8") as f:
        json.dump({"at": __import__("datetime").datetime.utcnow().isoformat() + "Z",
                   "bundles": out}, f, indent=2)
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
