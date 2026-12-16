#!/usr/bin/env python3
"""
Convert KHR_mesh_quantization GLB files into plain float GLBs.

Why this exists
---------------
The 3DAssets.dev catalogue stores mesh attributes as normalised integers and
declares `KHR_mesh_quantization` in `extensionsRequired`. A glTF reader that does
not implement that extension MUST refuse the file, so 17 of the 18 imported
models could not be loaded while the one model without the extension loaded
fine.

This tool rewrites the geometry into the unextended core format: every mesh
attribute accessor becomes FLOAT, indices keep their integer type, interleaved
buffer views are unpacked into tightly packed ones, min/max are recomputed, and
the extension declarations are dropped. Positions and normals keep the exact
normalised values, so the node transforms that compensate quantisation still
produce the same geometry.

Original files are never modified: output goes to a separate directory.

Usage:
    python3 tooling/dequantize_glb.py <source_dir> <output_dir>

Exit: 0 = every file converted, 1 = at least one file failed.
"""

from __future__ import annotations

import json
import os
import struct
import sys

COMPONENT_SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
COMPONENT_FMT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
TYPE_COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}
NORMALIZE_DIV = {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}


def read_glb(path: str) -> tuple[dict, bytes]:
    blob = open(path, "rb").read()
    if blob[0:4] != b"glTF":
        raise ValueError("not a GLB")
    version = struct.unpack("<I", blob[4:8])[0]
    if version != 2:
        raise ValueError(f"unsupported glTF version {version}")
    length = struct.unpack("<I", blob[8:12])[0]
    if length != len(blob):
        raise ValueError("declared length does not match file size")
    doc, binary, offset = None, b"", 12
    while offset < len(blob):
        chunk_len, chunk_type = struct.unpack("<II", blob[offset:offset + 8])
        data = blob[offset + 8:offset + 8 + chunk_len]
        if chunk_type == 0x4E4F534A:
            doc = json.loads(data)
        elif chunk_type == 0x004E4942:
            binary = data
        offset += 8 + chunk_len
    if doc is None:
        raise ValueError("no JSON chunk")
    return doc, binary


def write_glb(path: str, doc: dict, binary: bytes) -> None:
    json_bytes = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * ((4 - len(json_bytes) % 4) % 4)
    binary += b"\x00" * ((4 - len(binary) % 4) % 4)
    total = 12 + 8 + len(json_bytes) + (8 + len(binary) if binary else 0)
    out = bytearray()
    out += b"glTF" + struct.pack("<II", 2, total)
    out += struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    if binary:
        out += struct.pack("<II", len(binary), 0x004E4942) + binary
    open(path, "wb").write(bytes(out))


def read_accessor(doc: dict, binary: bytes, index: int) -> list[tuple]:
    acc = doc["accessors"][index]
    count = acc["count"]
    n = TYPE_COUNT[acc["type"]]
    ctype = acc["componentType"]
    size = COMPONENT_SIZE[ctype]
    fmt = "<" + COMPONENT_FMT[ctype] * n
    if "bufferView" not in acc:
        return [tuple([0] * n) for _ in range(count)]
    view = doc["bufferViews"][acc["bufferView"]]
    base = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    stride = view.get("byteStride") or size * n
    out = []
    for i in range(count):
        off = base + i * stride
        out.append(struct.unpack_from(fmt, binary, off))
    return out


def convert(src: str, dst: str) -> dict:
    doc, binary = read_glb(src)
    accessors = doc.get("accessors", [])
    views = doc.get("bufferViews", [])

    # Which accessors are indices (keep integer) and which are attributes.
    index_accessors: set[int] = set()
    attribute_accessors: set[int] = set()
    for mesh in doc.get("meshes", []):
        for prim in mesh.get("primitives", []):
            if "indices" in prim:
                index_accessors.add(prim["indices"])
            for acc_index in (prim.get("attributes") or {}).values():
                attribute_accessors.add(acc_index)

    # Which buffer views hold image payloads (must be preserved verbatim).
    image_views = {img["bufferView"] for img in doc.get("images", []) if "bufferView" in img}
    accessor_views = {a["bufferView"] for a in accessors if "bufferView" in a}

    new_binary = bytearray()
    new_views: list[dict] = []
    acc_to_view: dict[int, int] = {}
    converted = 0

    for index, acc in enumerate(accessors):
        values = read_accessor(doc, binary, index)
        ctype = acc["componentType"]
        n = TYPE_COUNT[acc["type"]]
        keep_integer = index in index_accessors and index not in attribute_accessors

        if keep_integer:
            fmt = "<" + COMPONENT_FMT[ctype] * n
            payload = b"".join(struct.pack(fmt, *v) for v in values)
            component = ctype
            normalized = False
        else:
            if acc.get("normalized") and ctype in NORMALIZE_DIV:
                div = NORMALIZE_DIV[ctype]
                floats = [tuple(max(v[j] / div, -1.0) if ctype in (5120, 5122) else v[j] / div
                                for j in range(n)) for v in values]
            else:
                floats = [tuple(float(x) for x in v) for v in values]
            payload = b"".join(struct.pack("<" + "f" * n, *v) for v in floats)
            component = 5126
            normalized = False
            acc["min"] = [min(v[j] for v in floats) for j in range(n)]
            acc["max"] = [max(v[j] for v in floats) for j in range(n)]
            converted += 1

        offset = len(new_binary)
        new_binary += payload
        new_binary += b"\x00" * ((4 - len(new_binary) % 4) % 4)
        new_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(payload),
            "target": 34963 if keep_integer else 34962,
        })
        acc_to_view[index] = len(new_views) - 1
        acc["bufferView"] = acc_to_view[index]
        acc["byteOffset"] = 0
        acc["componentType"] = component
        acc["normalized"] = normalized

    # Preserve non-accessor buffer views (embedded images) byte for byte.
    old_to_new: dict[int, int] = {}
    for old_index, view in enumerate(views):
        if old_index in accessor_views:
            continue
        start = view.get("byteOffset", 0)
        payload = binary[start:start + view["byteLength"]]
        offset = len(new_binary)
        new_binary += payload
        new_binary += b"\x00" * ((4 - len(new_binary) % 4) % 4)
        new_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(payload),
                          **({"target": view["target"]} if "target" in view else {})})
        old_to_new[old_index] = len(new_views) - 1

    for image in doc.get("images", []):
        if "bufferView" in image:
            image["bufferView"] = old_to_new[image["bufferView"]]

    doc["bufferViews"] = new_views
    doc["buffers"] = [{"byteLength": len(new_binary)}]

    removed = []
    for key in ("extensionsUsed", "extensionsRequired"):
        if key in doc:
            kept = [e for e in doc[key] if e != "KHR_mesh_quantization"]
            if len(kept) != len(doc[key]):
                removed.append(key)
            if kept:
                doc[key] = kept
            else:
                del doc[key]
    if "extensions" in doc and not doc["extensions"]:
        del doc["extensions"]

    write_glb(dst, doc, bytes(new_binary))
    return {"converted_attributes": converted, "views": len(new_views),
            "bytes": os.path.getsize(dst), "removed_extension_from": removed}


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src_dir, dst_dir = sys.argv[1], sys.argv[2]
    os.makedirs(dst_dir, exist_ok=True)
    failures = 0
    for name in sorted(os.listdir(src_dir)):
        if not name.endswith(".glb"):
            continue
        src = os.path.join(src_dir, name)
        dst = os.path.join(dst_dir, name)
        try:
            info = convert(src, dst)
            print(f"[OK]   {name:58s} attrs={info['converted_attributes']:3d} "
                  f"views={info['views']:3d} bytes={info['bytes']:7d} removed={info['removed_extension_from']}")
        except Exception as exc:  # noqa: BLE001 - report and continue
            failures += 1
            print(f"[FAIL] {name}: {exc}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
