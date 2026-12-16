#!/usr/bin/env python3
"""
Licence normalisation and CC0 allow-list for ELARUNE asset acquisition.

Why this exists
---------------
The 3DAssets.dev connector refuses every download with
`Current item licence is not confirmed CC0: cc0-1.0` because its gate
normalises `cc0-1.0` to `cc010` (the `1.0` collapses to `10`) while the
allow-list only contains `cc01`. The catalogue's canonical CC0 label can
therefore never pass.

This module is the corrected, tested policy. It accepts every canonical CC0
spelling and classifies the Creative Commons family explicitly so that
non-commercial, no-derivative, share-alike and attribution licences are never
mistaken for CC0.

The connector itself lives in AndroidHarness plugin storage and is not modified
by this project; tooling/test_licence_policy.py proves the logic that the
connector patch should adopt.
"""

from __future__ import annotations

import re

#: CC0 slugs as providers publish them (already normalised).
CC0_SLUGS = {
    "cc0",
    "cc01",        # "cc0-1.0" without the decimal point confusion
    "cc010",       # naive normalisation of "cc0-1.0"
    "cczero",
    "cczerouniversal",
    "cc01universal",
    "cc010universal",
    "creativecommonszero",
    "publicdomain",
    "pd",
}

#: Substrings that identify a CC0 grant in free-text licence names.
CC0_HINTS = ("cc0", "creativecommonszero", "publicdomain", "cc-zero")


def normalize(value: object) -> str:
    """Lowercase and drop every non-alphanumeric character."""
    return re.sub(r"[^a-z0-9]+", "", str(value or "").lower())


def family(value: object) -> str:
    """Classify a licence string into a Creative Commons family.

    Returns one of: cc0, cc_by, cc_by_sa, cc_by_nc, cc_by_nd, cc_by_nc_sa,
    cc_by_nc_nd, public_domain, unknown.
    """
    text = normalize(value)
    if not text:
        return "unknown"
    if text in CC0_SLUGS or any(hint in text for hint in CC0_HINTS):
        return "cc0"
    if text in {"publicdomain", "pd", "pdmark", "ccpublicdomain"}:
        return "public_domain"
    if "ccby" in text or "creativecommonsattribution" in text:
        has_nc = "nc" in _tokens(text) or "noncommercial" in text
        has_nd = "nd" in _tokens(text) or "noderiv" in text
        has_sa = "sa" in _tokens(text) or "sharealike" in text
        if has_nc and has_sa:
            return "cc_by_nc_sa"
        if has_nc and has_nd:
            return "cc_by_nc_nd"
        if has_nc:
            return "cc_by_nc"
        if has_nd:
            return "cc_by_nd"
        if has_sa:
            return "cc_by_sa"
        return "cc_by"
    return "unknown"


def _tokens(text: str) -> set[str]:
    """Split a normalised licence string into 2-letter tokens after 'by'."""
    match = re.search(r"ccby(.*)", text)
    if not match:
        return set()
    tail = match.group(1)
    return {tail[i:i + 2] for i in range(0, len(tail), 2)} if tail else set()


#: Families approved for automatic download into this project.
APPROVED = {"cc0", "public_domain"}

#: Families that are blocked by default and need explicit owner approval.
BLOCKED = {"cc_by", "cc_by_sa", "cc_by_nc", "cc_by_nd", "cc_by_nc_sa", "cc_by_nc_nd"}


def is_cc0(licence: object) -> bool:
    """True only for a CC0 or public-domain grant."""
    return family(licence) in APPROVED


def decision(licence: object) -> dict:
    """Return a small machine-readable decision record."""
    fam = family(licence)
    if fam in APPROVED:
        return {"allowed": True, "family": fam, "reason": "CC0/public domain"}
    if fam in BLOCKED:
        return {"allowed": False, "family": fam, "reason": "blocked: requires owner approval"}
    return {"allowed": False, "family": fam, "reason": "unknown licence"}
