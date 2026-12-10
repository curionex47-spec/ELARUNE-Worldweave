#!/usr/bin/env python3
"""
Static integrity check for the ELARUNE Godot project.

This exists because the Godot binary is not available in this environment: it is
the strongest verification possible without the engine. It is NOT a substitute
for running the game. Every check below reports exactly what it inspected.

Usage:  python3 tooling/validate_project.py [project_root]
Exit:   0 = all hard checks passed, 1 = at least one hard check failed.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent

HARD_FAILURES: list[str] = []
WARNINGS: list[str] = []
CHECKS: list[tuple[str, str, str]] = []


def record(name: str, ok: bool, detail: str, hard: bool = True) -> None:
    status = "PASS" if ok else ("FAIL" if hard else "WARN")
    CHECKS.append((status, name, detail))
    if not ok:
        (HARD_FAILURES if hard else WARNINGS).append(f"{name}: {detail}")


def read(p: Path) -> str:
    return p.read_text(encoding="utf-8", errors="replace")


# --------------------------------------------------------------------- 1. files
def check_project_file() -> None:
    pg = ROOT / "project.godot"
    if not pg.exists():
        record("project.godot present", False, str(pg))
        return
    text = read(pg)
    record("project.godot present", True, "parsed")

    m = re.search(r'run/main_scene="res://([^"]+)"', text)
    main_ok = bool(m) and (ROOT / m.group(1)).exists()
    record("main scene exists", main_ok, m.group(1) if m else "run/main_scene missing")

    autoloads = dict(re.findall(r'^(\w+)="\*res://([^"]+)"', text, re.M))
    record("autoloads declared", len(autoloads) == 5, ", ".join(sorted(autoloads)))
    for name, rel in autoloads.items():
        record(f"autoload {name} script exists", (ROOT / rel).exists(), rel)


# ------------------------------------------------------------- 2. GDScript scan
def gd_files() -> list[Path]:
    return sorted(p for p in ROOT.rglob("*.gd") if ".godot" not in p.parts)


def strip_strings_and_comments(src: str) -> str:
    out: list[str] = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c == "#":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if c in "\"'":
            quote = c
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == quote:
                    i += 1
                    break
                i += 1
            out.append('""')
            continue
        out.append(c)
        i += 1
    return "".join(out)


def check_brackets(path: Path, src: str) -> None:
    clean = strip_strings_and_comments(src)
    pairs = {")": "(", "]": "[", "}": "{"}
    stack: list[tuple[str, int]] = []
    line = 1
    for ch in clean:
        if ch == "\n":
            line += 1
        elif ch in "([{":
            stack.append((ch, line))
        elif ch in ")]}":
            if not stack:
                record(f"brackets {path.relative_to(ROOT)}", False, f"stray '{ch}' on line {line}")
                return
            opener, oline = stack.pop()
            if opener != pairs[ch]:
                record(f"brackets {path.relative_to(ROOT)}", False,
                       f"'{opener}' line {oline} closed by '{ch}' line {line}")
                return
    if stack:
        opener, oline = stack[-1]
        record(f"brackets {path.relative_to(ROOT)}", False, f"unclosed '{opener}' opened line {oline}")
        return
    record(f"brackets {path.relative_to(ROOT)}", True, "balanced")


def check_indentation(path: Path, src: str) -> None:
    bad: list[int] = []
    for idx, line in enumerate(src.splitlines(), start=1):
        if not line.strip():
            continue
        if line.startswith(" "):
            bad.append(idx)
        elif "\t " in line[: len(line) - len(line.lstrip())]:
            bad.append(idx)
    record(f"tabs {path.relative_to(ROOT)}", not bad,
           "indentation uses tabs" if not bad else f"space indentation on lines {bad[:5]}")


CLASS_DECL = re.compile(r"^class_name\s+(\w+)", re.M)
MEMBER_DECL = re.compile(
    r"^(?:static\s+)?func\s+(\w+)|^const\s+(\w+)|^static\s+var\s+(\w+)|^var\s+(\w+)"
    r"|^signal\s+(\w+)|^enum\s+(\w+)|^@export\s+var\s+(\w+)",
    re.M,
)


def build_symbol_table(files: list[Path]) -> dict[str, dict]:
    table: dict[str, dict] = {}
    for f in files:
        src = read(f)
        m = CLASS_DECL.search(src)
        if not m:
            continue
        name = m.group(1)
        members = set()
        for groups in MEMBER_DECL.findall(src):
            for g in groups:
                if g:
                    members.add(g)
        if name in table:
            record("unique class_name", False, f"{name} declared twice ({f} and {table[name]['path']})")
        table[name] = {"path": str(f.relative_to(ROOT)), "members": members, "src": src}
    pg = read(ROOT / "project.godot")
    for autoload_name, rel in re.findall(r'^(\w+)="\*res://([^"]+)"', pg, re.M):
        f = ROOT / rel
        if not f.exists():
            continue
        src = read(f)
        members = set()
        for groups in MEMBER_DECL.findall(src):
            for g in groups:
                if g:
                    members.add(g)
        table[autoload_name] = {"path": rel, "members": members, "src": src, "autoload": True}
    record("class_name registry", True, f"{len(table)} types indexed (classes + autoloads)")
    return table


RES_PATH = re.compile(r'res://([^"\')\s]+)')
STATIC_CALL = re.compile(r"\b([A-Z]\w+)\.(\w+)\b")


def check_res_paths(path: Path, src: str) -> None:
    missing = []
    for rel in set(RES_PATH.findall(src)):
        rel_clean = rel.strip("\"'")
        if not (ROOT / rel_clean).exists():
            missing.append(rel_clean)
    record(f"res:// paths {path.relative_to(ROOT)}", not missing,
           "all referenced paths exist" if not missing else f"missing: {missing}")


def check_static_members(path: Path, src: str, table: dict[str, dict]) -> None:
    problems = []
    clean = strip_strings_and_comments(src)
    for cls, member in STATIC_CALL.findall(clean):
        if cls not in table:
            continue
        # Skip the file's own self-references and inner-class construction.
        # Methods every Object already has; not part of a script's own surface.
        OBJECT_METHODS = {
            "new", "instance", "instantiate", "call", "callv", "get", "set",
            "has_method", "connect", "disconnect", "emit_signal", "free",
            "queue_free", "duplicate", "is_valid", "get_class", "notify_deferred",
        }
        if member in OBJECT_METHODS:
            continue
        if member not in table[cls]["members"]:
            problems.append(f"{cls}.{member}")
    record(f"static members {path.relative_to(ROOT)}", not problems,
           "all referenced members exist" if not problems else f"unknown: {sorted(set(problems))}")


def check_input_actions(files: list[Path]) -> None:
    gs = ROOT / "scripts/autoload/game_state.gd"
    declared = set(re.findall(r'_add_action\("(\w+)"', read(gs)))
    used = set()
    for f in files:
        src = read(f)
        used |= set(re.findall(r'Input\.is_action(?:_just_pressed|_pressed)?\("(\w+)"', src))
        used |= set(re.findall(r'Input\.get_vector\("(\w+)", "(\w+)", "(\w+)", "(\w+)"\)', src))
    flat = set()
    for item in used:
        if isinstance(item, tuple):
            flat |= set(item)
        else:
            flat.add(item)
    unknown = sorted(flat - declared)
    record("input actions", not unknown,
           f"{len(declared)} declared, all references resolve" if not unknown else f"unknown actions: {unknown}")


# -------------------------------------------- 2b. GDScript type-inference hazards
# `var x := <Variant expression>` is a HARD COMPILE ERROR in GDScript
# ("Cannot infer the type of ... because the value doesn't have a set type").
# These are the four shapes that produced it during authoring.
VARIANT_ASSIGN = re.compile(
    r"^\s*var\s+\w+\s*:=\s*(?:\w+\.)?(?:get|call)\("
    r"|^\s*var\s+\w+\s*:=\s*ThemeService\.get_setting\("
    r"|^\s*var\s+\w+\s*:=\s*\w+\["
)


def check_variant_inference(path: Path, src: str) -> None:
    hits = []
    for idx, line in enumerate(src.splitlines(), start=1):
        stripped = line.strip()
        if stripped.startswith("#"):
            continue
        if VARIANT_ASSIGN.search(line):
            hits.append(f"line {idx}: {stripped[:70]}")
    record(f"type inference {path.relative_to(ROOT)}", not hits,
           "no ':=' on Variant-returning expressions" if not hits else str(hits))


# ------------------------------------------------------------------- 3. scenes
EXT_RES = re.compile(r'\[ext_resource type="[^"]+" path="res://([^"]+)"')
NODE_LINE = re.compile(r'^\[node name="([^"]+)"(?: type="([^"]+)")?(?: parent="([^"]+)")?', re.M)


def check_scenes() -> None:
    for scene in sorted(ROOT.rglob("*.tscn")):
        src = read(scene)
        missing = [rel for rel in EXT_RES.findall(src) if not (ROOT / rel).exists()]
        record(f"scene resources {scene.relative_to(ROOT)}", not missing,
               "all ext_resources exist" if not missing else f"missing {missing}")

        nodes = NODE_LINE.findall(src)
        names = {n[0] for n in nodes if not n[2]}
        bad_parents = []
        for name, _type, parent in nodes:
            if not parent:
                continue
            if parent == ".":
                continue
            parts = parent.split("/")
            if parts[-1] not in names:
                bad_parents.append(f"{name} under {parent}")
        record(f"scene tree {scene.relative_to(ROOT)}", not bad_parents,
               f"{len(nodes)} node(s), parents resolve" if not bad_parents else f"bad parents: {bad_parents}")


# --------------------------------------------------------------------- 4. data
def check_data() -> None:
    data = ROOT / "data"
    parsed: dict[str, object] = {}
    for name in ["items", "crops", "recipes", "quests", "resonances", "locations", "npc_schedules"]:
        f = data / f"{name}.json"
        if not f.exists():
            record(f"data {name}.json", False, "missing")
            continue
        try:
            parsed[name] = json.loads(read(f))
            record(f"data {name}.json", True, f"{len(parsed[name])} entries")
        except json.JSONDecodeError as exc:
            record(f"data {name}.json", False, f"{exc}")

    items = {i["id"] for i in parsed.get("items", [])}
    record("item ids unique", len(items) == len(parsed.get("items", [])), f"{len(items)} unique")

    bad = []
    for r in parsed.get("recipes", []):
        for item_id in r.get("inputs", {}):
            if item_id not in items:
                bad.append(f"{r['id']} input {item_id}")
        if r.get("output") not in items:
            bad.append(f"{r['id']} output {r['output']}")
    record("recipe references", not bad, "all inputs/outputs exist" if not bad else str(bad))

    bad = []
    for c in parsed.get("crops", []):
        for key in ("seed_item_id", "harvest_item_id"):
            if c.get(key) not in items:
                bad.append(f"{c['id']}.{key}={c.get(key)}")
    record("crop references", not bad, "seed and harvest items exist" if not bad else str(bad))

    bad = []
    for q in parsed.get("quests", []):
        for item_id in q.get("reward_items", {}):
            if item_id not in items:
                bad.append(f"{q['id']} reward {item_id}")
        if len(q.get("steps", [])) < 1:
            bad.append(f"{q['id']} has no steps")
    record("quest references", not bad, "reward items and steps valid" if not bad else str(bad))

    ids = re.findall(r'const (?:ITEM_\w+|QUEST_\w+|FLAG_\w+) := "([^"]+)"', read(ROOT / "scripts/core/game_ids.gd"))
    record("game_ids declared", len(ids) >= 18, f"{len(ids)} stable ids")

    # Every GameIds.ITEM_* string must exist in items.json.
    item_consts = set(re.findall(r'const ITEM_\w+ := "([^"]+)"', read(ROOT / "scripts/core/game_ids.gd")))
    unknown = sorted(item_consts - items - {"reed_fibre", "sap_resin"})
    missing_in_json = sorted(item_consts - items)
    record("item constants match data", not missing_in_json,
           "all item constants exist in items.json" if not missing_in_json else f"missing {missing_in_json}")


# ------------------------------------------------------------------- 5. reports
def check_reports() -> None:
    reports = ROOT / "reports"
    latest = sorted(p.name for p in reports.glob("(latest) *"))
    record("report rotation", len(latest) == 1,
           f"exactly one latest: {latest[0]}" if len(latest) == 1 else f"found {latest}")


def main() -> int:
    check_project_file()
    files = gd_files()
    record("gdscript files found", len(files) > 0, f"{len(files)} files")

    for f in files:
        src = read(f)
        check_brackets(f, src)
        check_indentation(f, src)
        check_res_paths(f, src)
        check_variant_inference(f, src)

    table = build_symbol_table(files)
    for f in files:
        check_static_members(f, read(f), table)
    check_input_actions(files)
    check_scenes()
    check_data()
    check_reports()

    print("=" * 78)
    print("ELARUNE STATIC PROJECT VALIDATION")
    print("=" * 78)
    for status, name, detail in CHECKS:
        if status != "PASS":
            print(f"[{status}] {name}: {detail}")
    print("-" * 78)
    passed = sum(1 for c in CHECKS if c[0] == "PASS")
    print(f"{passed}/{len(CHECKS)} checks passed, {len(HARD_FAILURES)} failed, {len(WARNINGS)} warnings")
    if HARD_FAILURES:
        print("\nFAILED:")
        for f in HARD_FAILURES:
            print("  -", f)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
