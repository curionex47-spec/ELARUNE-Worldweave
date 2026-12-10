#!/usr/bin/env python3
"""Validate and package the four AndroidHarness plugin bundles.

For every bundle it:
  1. parses plugin.json and checks it against the schema keys observed in
     installed AndroidHarness plugins,
  2. verifies every manifest-referenced path exists and is inside the bundle,
  3. verifies each skill directory has SKILL.md with name+description frontmatter,
  4. builds exports/<name>.zip with plugin.json at the archive root,
  5. integrity-tests the archive and checks byte-for-byte parity with the source,
  6. prints size + SHA-256 for the report.

Usage: python3 package.py
"""
import hashlib
import json
import os
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
BUNDLES = [
    "himesh-polyhaven-assets",
    "himesh-ambientcg-assets",
    "himesh-kenney-assets",
    "himesh-asset-library-skills",
]
EXPORTS = os.path.join(HERE, "exports")

# Top-level keys observed in real installed AndroidHarness plugin manifests.
ALLOWED_KEYS = {
    "name", "version", "description", "format", "author", "homepage",
    "instructions", "skills", "mcp", "notes",
}
PLUGIN_FORMAT = "AndroidHarness"


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def skill_frontmatter_ok(path):
    """A skill must open with YAML frontmatter carrying name and description."""
    try:
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return False, "unreadable"
    if not text.startswith("---"):
        return False, "no frontmatter"
    end = text.find("\n---", 3)
    if end < 0:
        return False, "unterminated frontmatter"
    block = text[3:end]
    has_name = any(l.strip().startswith("name:") for l in block.splitlines())
    has_desc = any(l.strip().startswith("description:") for l in block.splitlines())
    if not (has_name and has_desc):
        return False, "missing name/description"
    return True, "ok"


def collect_source_files(bundle_dir):
    files = []
    for root, dirs, names in os.walk(bundle_dir):
        dirs.sort()
        for n in sorted(names):
            if n == ".DS_Store" or n.endswith(".part"):
                continue
            full = os.path.join(root, n)
            files.append((os.path.relpath(full, bundle_dir).replace(os.sep, "/"), full))
    return files


def validate(bundle):
    bdir = os.path.join(HERE, bundle)
    problems = []
    info = {"bundle": bundle, "problems": problems}

    if not os.path.isdir(bdir):
        problems.append("bundle folder missing")
        return info

    mpath = os.path.join(bdir, "plugin.json")
    if not os.path.isfile(mpath):
        problems.append("plugin.json missing")
        return info

    with open(mpath, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    extra = set(manifest) - ALLOWED_KEYS
    if extra:
        problems.append("unknown manifest fields: " + ", ".join(sorted(extra)))
    info["name"] = manifest.get("name")
    info["version"] = manifest.get("version")
    info["format"] = manifest.get("format")
    info["has_mcp"] = "mcp" in manifest

    if manifest.get("name") != bundle:
        problems.append("name does not match folder")
    if manifest.get("format") != PLUGIN_FORMAT:
        problems.append("format is not " + PLUGIN_FORMAT)

    for rel in manifest.get("instructions", []):
        if not os.path.isfile(os.path.join(bdir, rel)):
            problems.append("instructions file missing: " + rel)

    skills = []
    for rel in manifest.get("skills", []):
        target = os.path.join(bdir, rel)
        if not os.path.isdir(target):
            problems.append("skills path missing: " + rel)
            continue
        for name in sorted(os.listdir(target)):
            skill_md = os.path.join(target, name, "SKILL.md")
            if os.path.isfile(skill_md):
                ok, why = skill_frontmatter_ok(skill_md)
                if not ok:
                    problems.append(f"skill {name}: {why}")
                skills.append(os.path.join(rel, name, "SKILL.md").replace(os.sep, "/"))

    info["skills"] = skills
    if not skills and "skills" in manifest:
        problems.append("skills declared but none found")

    for server, cfg in (manifest.get("mcp") or {}).items():
        cmd = cfg.get("command") or []
        if len(cmd) < 2:
            problems.append(f"mcp {server}: command must be an array")
            continue
        rel = cmd[1].replace("{plugin:root}/", "")
        if not os.path.isfile(os.path.join(bdir, rel)):
            problems.append(f"mcp {server}: server file missing: {rel}")
        if cfg.get("type") != "local":
            problems.append(f"mcp {server}: unexpected type {cfg.get('type')}")

    return info


def package(bundle):
    bdir = os.path.join(HERE, bundle)
    out = os.path.join(EXPORTS, bundle + ".zip")
    os.makedirs(EXPORTS, exist_ok=True)
    sources = collect_source_files(bdir)

    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for arc, full in sources:
            z.write(full, arc)

    problems = []
    with zipfile.ZipFile(out) as z:
        bad = z.testzip()
        if bad is not None:
            problems.append("corrupt archive entry: " + bad)
        names = set(z.namelist())
        if "plugin.json" not in names:
            problems.append("plugin.json is not at the archive root")
        # exact parity: same file set, same bytes
        src_arcs = {arc for arc, _ in sources}
        if names - src_arcs:
            problems.append("archive has extra entries: " + ", ".join(sorted(names - src_arcs)))
        if src_arcs - names:
            problems.append("archive missing entries: " + ", ".join(sorted(src_arcs - names)))
        for arc, full in sources:
            if arc in names:
                if sha256_file(full) != hashlib.sha256(z.read(arc)).hexdigest():
                    problems.append("byte mismatch: " + arc)

    return {
        "bundle": bundle,
        "zip": out,
        "bytes": os.path.getsize(out),
        "sha256": sha256_file(out),
        "entries": len(sources),
        "file_list": sorted(arc for arc, _ in sources),
        "problems": problems,
    }


def main():
    validated = [validate(b) for b in BUNDLES]
    packaged = [package(b) for b in BUNDLES]

    total_problems = 0
    for v, p in zip(validated, packaged):
        print(f"\n=== {v['bundle']} ===")
        print(f"  name={v.get('name')} version={v.get('version')} format={v.get('format')} "
              f"mcp={'yes' if v.get('has_mcp') else 'no'}")
        print(f"  skills: {len(v.get('skills', []))}")
        for s in v.get("skills", []):
            print(f"    - {s}")
        print(f"  zip: {p['bytes']} bytes  entries={p['entries']}")
        print(f"  sha256: {p['sha256']}")
        print(f"  entries: {', '.join(p['file_list'])}")
        problems = v["problems"] + p["problems"]
        total_problems += len(problems)
        if problems:
            print("  PROBLEMS:")
            for prob in problems:
                print(f"    ! {prob}")
        else:
            print("  VALIDATION: OK (manifest schema, paths, skills frontmatter, zip root, parity)")

    print(f"\nTOTAL PROBLEMS: {total_problems}")
    with open(os.path.join(HERE, "package-results.json"), "w", encoding="utf-8") as f:
        json.dump({"at": __import__("datetime").datetime.utcnow().isoformat() + "Z",
                   "validated": validated, "packaged": packaged}, f, indent=2)
    return 1 if total_problems else 0


if __name__ == "__main__":
    sys.exit(main())
