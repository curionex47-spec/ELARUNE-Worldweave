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



# ------------------------------------- 2c. GDScript scope and loop-variable typing
# TWO confirmed editor errors came from this exact family:
#   (1) `var cx := sx2 * ...` where sx2 came from `for sx2 in [-1.0, 1.0]`
#       -> an untyped literal Array, so the element is Variant and `:=` cannot infer.
#   (2) `sz` used at the `for sx` indent level, outside the `for sz` body
#       -> "Identifier sz not declared in the current scope".
# These checks model both, per file, with indentation-aware block ranges.

FOR_DECL = re.compile(
    r"^(?P<indent>\t*)for\s+(?P<var>\w+)(?:\s*:\s*[\w\[\]]+)?\s+in\s+(?P<iter>.+?)\s*:\s*(?:#.*)?$"
)
BARE_ARRAY_DECL = re.compile(r"^\s*var\s+(\w+)\s*:\s*(?:Array|Dictionary)\s*(?:=|$)")
UNTYPED_INIT_DECL = re.compile(r"^\s*var\s+(\w+)\s*:=\s*(?:\[|\{|Array\.new\(\)|\{\})")
TYPED_ARRAY_DECL = re.compile(r"^\s*var\s+(\w+)\s*:\s*Array\[")


def _iterable_is_untyped(iter_expr: str, untyped_names: set[str]) -> bool:
    e = iter_expr.strip()
    if e.startswith("[") or e.startswith("{"):
        return True
    if e.endswith(".keys()") or e.endswith(".values()") or e.endswith(".all()"):
        return True
    head = re.match(r"^(\w+)$", e)
    if head and head.group(1) in untyped_names:
        return True
    return False


def check_loop_scope(path: Path, src: str) -> None:
    lines = src.splitlines()
    untyped: set[str] = set()
    typed_arrays: set[str] = set()
    for line in lines:
        m = TYPED_ARRAY_DECL.match(line)
        if m:
            typed_arrays.add(m.group(1))
            continue
        m = BARE_ARRAY_DECL.match(line) or UNTYPED_INIT_DECL.match(line)
        if m:
            untyped.add(m.group(1))

    leaks: list[str] = []
    inferences: list[str] = []

    for idx, line in enumerate(lines):
        if line.strip().startswith("#"):
            continue
        m = FOR_DECL.match(line)
        if not m:
            continue
        indent = len(m.group("indent"))
        var = m.group("var")
        iter_expr = m.group("iter")

        # Body = following lines with greater indentation.
        body_end = idx
        for j in range(idx + 1, len(lines)):
            if not lines[j].strip():
                body_end = j
                continue
            if len(lines[j]) - len(lines[j].lstrip("\t")) <= indent:
                break
            body_end = j

        # (A) scope leak: any use of `var` at indent <= its loop indent, after the body.
        for j in range(body_end + 1, len(lines)):
            text = lines[j]
            if not text.strip() or text.strip().startswith("#"):
                continue
            cur_indent = len(text) - len(text.lstrip("\t"))
            if cur_indent < indent:
                break
            if re.match(r"^\s*for\s+%s\b" % re.escape(var), text) or re.match(
                r"^\s*var\s+%s\b" % re.escape(var), text
            ):
                break
            if cur_indent <= indent and re.search(r"\b%s\b" % re.escape(var), text):
                leaks.append(f"line {j + 1}: '{var}' used at indent {cur_indent}, declared at indent {indent}")

        # (B) inference from an untyped loop element.
        if not _iterable_is_untyped(iter_expr, untyped):
            continue
        for j in range(idx + 1, body_end + 1):
            body_line = lines[j]
            m2 = re.match(r"^\s*var\s+\w+\s*:=\s*(.+)$", body_line)
            if not m2:
                continue
            rhs = m2.group(1).split("#")[0].strip()
            if " as " in rhs:
                continue
            if not re.match(r"^%s\b" % re.escape(var), rhs):
                continue
            inferences.append(f"line {j + 1}: ':=' starts with untyped loop var '{var}': {rhs[:64]}")

    record(f"loop scope {path.relative_to(ROOT)}", not leaks,
           "no out-of-scope loop variable use" if not leaks else str(leaks))
    record(f"loop inference {path.relative_to(ROOT)}", not inferences,
           "no ':=' over untyped loop elements" if not inferences else str(inferences))



# ---------------------------------------- 2d. warning classes the editor reports
# These mirror Godot 4.7 warnings that appear in the Debugger panel:
#   INT_AS_ENUM_WITHOUT_CAST, INTEGER_DIVISION, SHADOWED (parameter vs function),
#   UNUSED_PRIVATE_CLASS_VARIABLE, UNUSED_VARIABLE.
ENUM_PROP = re.compile(r"\.(physical_keycode|keycode|unicode|button_index)\s*=\s*int\(")
INT_DIV_LITERAL = re.compile(r"\b\w+\s*/\s*\d+\b")
UNUSED_PRIV_DECL = re.compile(r"^\s*var\s+(_\w+)\s*(?::[^=]+)?(?:=|$)")
FUNC_DECL = re.compile(r"^func\s+(\w+)\s*\(([^)]*)\)")


def check_warning_classes(path: Path, src: str) -> None:
    lines = src.splitlines()

    enum_hits = [f"line {i + 1}: {l.strip()[:70]}" for i, l in enumerate(lines)
                 if ENUM_PROP.search(l)]
    record(f"enum casts {path.relative_to(ROOT)}", not enum_hits,
           "no int() into an enum property" if not enum_hits else str(enum_hits))

    div_hits = []
    for i, l in enumerate(lines):
        code = l.split("#")[0]
        if " var " in code or code.strip().startswith("var "):
            if INT_DIV_LITERAL.search(code) and "float(" not in code and not re.search(r"\d+\.\d+", code):
                div_hits.append(f"line {i + 1}: {code.strip()[:70]}")
    record(f"integer division {path.relative_to(ROOT)}", not div_hits,
           "no integer division by a literal" if not div_hits else str(div_hits))

    func_names = {m.group(1) for m in (FUNC_DECL.match(l) for l in lines) if m}
    shadow_hits = []
    for i, l in enumerate(lines):
        m = FUNC_DECL.match(l)
        if not m:
            continue
        for param in m.group(2).split(","):
            pname = param.strip().split(":")[0].split("=")[0].strip()
            if pname.startswith("*") or pname.startswith("/"):
                pname = pname[1:]
            if pname and pname in func_names:
                shadow_hits.append(f"line {i + 1}: parameter '{pname}' shadows func {pname}()")
    record(f"parameter shadowing {path.relative_to(ROOT)}", not shadow_hits,
           "no parameter shadows a function" if not shadow_hits else str(shadow_hits))

    unused_priv = []
    for i, l in enumerate(lines):
        m = UNUSED_PRIV_DECL.match(l)
        if not m:
            continue
        name = m.group(1)
        uses = len(re.findall(r"\b%s\b" % re.escape(name), src))
        if uses <= 1:
            unused_priv.append(f"line {i + 1}: {name}")
    record(f"unused private vars {path.relative_to(ROOT)}", not unused_priv,
           "no unused private members" if not unused_priv else str(unused_priv))

    unused_local = []
    for i, l in enumerate(lines):
        m = re.match(r"^(\t*)var\s+(\w+)\s*(?::[^=]+)?:=", l)
        if not m:
            continue
        indent = len(m.group(1))
        name = m.group(2)
        used_after = False
        for j in range(i + 1, len(lines)):
            text = lines[j]
            if not text.strip():
                continue
            cur = len(text) - len(text.lstrip("\t"))
            if cur < indent:
                break
            if re.search(r"\b%s\b" % re.escape(name), text.split("#")[0]):
                used_after = True
                break
        if not used_after:
            unused_local.append(f"line {i + 1}: {name}")
    record(f"unused locals {path.relative_to(ROOT)}", not unused_local,
           "all locals are read" if not unused_local else str(unused_local))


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


# ---------------------------------------------------------- 5. imported assets
def check_imported_assets() -> None:
    """Provenance, integrity and placement checks for the imported CC0 GLB layer."""
    import hashlib

    kit = ROOT / "scripts/world/asset_kit.gd"
    record("imported asset kit", kit.is_file(), f"found {kit.relative_to(ROOT)}" if kit.is_file() else "scripts/world/asset_kit.gd missing")

    manifest_path = ROOT / "assets/external/3dassets-dev/manifest.json"
    if not manifest_path.is_file():
        record("imported manifest", False, "assets/external/3dassets-dev/manifest.json missing")
        return
    try:
        manifest = json.loads(read(manifest_path))
    except json.JSONDecodeError as exc:
        record("imported manifest", False, f"manifest is not valid JSON: {exc}")
        return
    entries = manifest.get("entries", [])
    record("imported manifest", bool(entries), f"{len(entries)} provenance entries")

    attribution: list[str] = []
    known: set[str] = set()
    for entry in entries:
        slug = str(entry.get("asset_id", ""))
        known.add(slug)
        for key in ("provider", "license", "source_url", "local_path", "recorded_at", "sha256"):
            if not entry.get(key):
                attribution.append(f"{slug}: missing {key}")
        if "cc0" not in str(entry.get("license", "")).lower():
            attribution.append(f"{slug}: licence not CC0 ({entry.get('license')})")
        rel = str(entry.get("local_path", ""))
        if rel.startswith("/") or ".." in rel.split("/"):
            attribution.append(f"{slug}: unsafe local_path {rel}")
        if not rel or not (ROOT / rel).is_file():
            attribution.append(f"{slug}: file missing at {rel}")
    record("imported provenance", not attribution,
           "; ".join(attribution[:5]) or f"{len(known)} entries fully attributed and present")

    broken: list[str] = []
    for entry in entries:
        slug = str(entry.get("asset_id", ""))
        rel = str(entry.get("local_path", ""))
        if not rel or not (ROOT / rel).is_file():
            continue
        blob = (ROOT / rel).read_bytes()
        if len(blob) < 20 or blob[0:4] != b"glTF":
            broken.append(f"{slug}: not a GLB")
            continue
        if int.from_bytes(blob[8:12], "little") != len(blob):
            broken.append(f"{slug}: declared length mismatch")
            continue
        if entry.get("sha256") and hashlib.sha256(blob).hexdigest() != entry["sha256"]:
            broken.append(f"{slug}: sha256 mismatch")
    record("imported GLB integrity", not broken,
           "; ".join(broken[:5]) or f"{len(known)} GLB files valid and hash-matched")

    # The runtime GLBs are the ones actually loaded; they must not require an
    # extension the engine may not implement (KHR_mesh_quantization was the
    # reason 17 of 18 models failed to load).
    runtime_problems: list[str] = []
    runtime_seen = 0
    for entry in entries:
        slug = str(entry.get("asset_id", ""))
        rel = str(entry.get("runtime_path", ""))
        if not rel:
            runtime_problems.append(f"{slug}: no runtime_path")
            continue
        path = ROOT / rel
        if not path.is_file():
            runtime_problems.append(f"{slug}: runtime file missing")
            continue
        runtime_seen += 1
        blob = path.read_bytes()
        if len(blob) < 20 or blob[0:4] != b"glTF":
            runtime_problems.append(f"{slug}: runtime not a GLB")
            continue
        json_len = int.from_bytes(blob[12:16], "little")
        try:
            doc = json.loads(blob[20:20 + json_len])
        except json.JSONDecodeError:
            runtime_problems.append(f"{slug}: runtime JSON chunk invalid")
            continue
        if doc.get("extensionsRequired"):
            runtime_problems.append(f"{slug}: still requires {doc['extensionsRequired']}")
        if entry.get("runtime_sha256") and hashlib.sha256(blob).hexdigest() != entry["runtime_sha256"]:
            runtime_problems.append(f"{slug}: runtime sha256 mismatch")
    record("imported runtime GLBs", not runtime_problems and runtime_seen == len(entries),
           "; ".join(runtime_problems[:5]) or f"{runtime_seen} runtime GLBs valid with no required extensions")

    plan_path = ROOT / "data/hearthvale_asset_placement.json"
    if not plan_path.is_file():
        record("imported placement", False, "data/hearthvale_asset_placement.json missing")
        return
    try:
        plan = json.loads(read(plan_path))
    except json.JSONDecodeError as exc:
        record("imported placement", False, f"placement JSON invalid: {exc}")
        return
    placements = plan.get("placements", [])
    anchors = {
        "shrine_lanterns", "shrine_center", "farm_beds", "hearthvale.lodge",
        "hearthvale.farm", "hearthvale.street", "hearthvale.bridge",
        "hearthvale.shrine", "hearthvale.overlook", "hearthvale.mill",
    }
    problems: list[str] = []
    seen: dict[tuple[float, float], int] = {}
    ids: dict[str, int] = {}
    for index, place in enumerate(placements, start=1):
        pid = str(place.get("poi", ""))
        if not pid:
            problems.append(f"#{index}: no stable id")
        elif pid in ids:
            problems.append(f"#{index}: duplicate id {pid} (also #{ids[pid]})")
        else:
            ids[pid] = index
        if str(place.get("model", "")) not in known:
            problems.append(f"#{index}: model not in manifest")
        if place.get("at") == "anchor":
            if place.get("anchor") not in anchors:
                problems.append(f"#{index}: unknown anchor {place.get('anchor')}")
        elif "x" not in place or "z" not in place:
            problems.append(f"#{index}: world placement without x/z")
        else:
            x, z = float(place["x"]), float(place["z"])
            if not (abs(x) < 90.0 and abs(z) < 90.0):
                problems.append(f"#{index}: coordinate outside the valley ({x}, {z})")
            key = (round(x, 2), round(z, 2))
            if key in seen:
                problems.append(f"#{index}: duplicate position {key}")
            seen[key] = index
        if float(place.get("scale", 1.0)) <= 0.0:
            problems.append(f"#{index}: non-positive scale")
    record("imported placement", not problems,
           "; ".join(problems[:5]) or f"{len(placements)} placements valid across {len(known)} models")

    # Spawn safety: the ground must collide from above and the player must have
    # both a fall guard and a ground-snapping spawn.
    terrain_src = read(ROOT / "scripts/world/terrain.gd") if (ROOT / "scripts/world/terrain.gd").is_file() else ""
    wayfarer_src = read(ROOT / "scripts/player/wayfarer.gd") if (ROOT / "scripts/player/wayfarer.gd").is_file() else ""
    spawn_src = read(ROOT / "scripts/world/hearthvale.gd") if (ROOT / "scripts/world/hearthvale.gd").is_file() else ""
    spawn_issues: list[str] = []
    if "faces.append(v00)\n\t\t\tfaces.append(v01)\n\t\t\tfaces.append(v11)" not in terrain_src:
        spawn_issues.append("terrain collision is not counter-clockwise from above")
    if "_guard_against_falling" not in wayfarer_src or "set_spawn_point" not in wayfarer_src:
        spawn_issues.append("wayfarer lacks the fall guard or spawn point")
    for needed in ("_checkpoint_is_sane", "_snap_player_to_ground", "set_spawn_point"):
        if needed not in spawn_src:
            spawn_issues.append(f"hearthvale spawn misses {needed}")
    record("spawn safety wiring", not spawn_issues,
           "; ".join(spawn_issues) or "CCW ground collision, checkpoint sanity, ground snap and fall guard wired")


# ------------------------------------------------------------------- 6. reports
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
        check_loop_scope(f, src)
        check_warning_classes(f, src)

    table = build_symbol_table(files)
    for f in files:
        check_static_members(f, read(f), table)
    check_input_actions(files)
    check_scenes()
    check_data()
    check_imported_assets()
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
