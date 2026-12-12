#!/usr/bin/env python3
"""
Regression tests for tooling/licence_policy.py.

Covers the exact values that broke the 3DAssets.dev connector, the CC0 aliases
providers publish, every blocked Creative Commons variant and malformed input.

Run:  python3 tooling/test_licence_policy.py
Exit: 0 = all passed, 1 = failures.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from licence_policy import decision, family, is_cc0, normalize  # noqa: E402


class TestNormalize(unittest.TestCase):
    def test_canonical_cc0_slug(self) -> None:
        # The exact value that the connector rejects today.
        self.assertEqual(normalize("cc0-1.0"), "cc010")

    def test_case_and_punctuation(self) -> None:
        self.assertEqual(normalize("CC0 1.0 Universal"), "cc010universal")
        self.assertEqual(normalize("  cc0_1.0 "), "cc010")
        self.assertEqual(normalize(None), "")
        self.assertEqual(normalize(123), "123")


class TestCc0Accepted(unittest.TestCase):
    def test_known_cc0_spellings(self) -> None:
        for value in [
            "cc0-1.0", "CC0 1.0 Universal", "CC0", "cc0", "CC0 1.0",
            "cc-zero", "CC Zero", "Creative Commons Zero", "Public Domain",
            "public-domain-mark", "PD",
        ]:
            with self.subTest(value=value):
                self.assertTrue(is_cc0(value), f"{value!r} should be CC0")

    def test_structured_license_object_slug(self) -> None:
        self.assertTrue(is_cc0({"slug": "cc0-1.0", "name": "CC0 1.0 Universal"}))

    def test_decision_record(self) -> None:
        result = decision("cc0-1.0")
        self.assertTrue(result["allowed"])
        self.assertEqual(result["family"], "cc0")


class TestBlocked(unittest.TestCase):
    def test_cc_variants_blocked(self) -> None:
        expected = {
            "CC BY 4.0": "cc_by",
            "CC BY-SA 4.0": "cc_by_sa",
            "CC BY-NC 4.0": "cc_by_nc",
            "CC BY-ND 4.0": "cc_by_nd",
            "CC BY-NC-SA 4.0": "cc_by_nc_sa",
            "CC BY-NC-ND 4.0": "cc_by_nc_nd",
        }
        for value, want in expected.items():
            with self.subTest(value=value):
                self.assertFalse(is_cc0(value))
                self.assertEqual(family(value), want)
                self.assertFalse(decision(value)["allowed"])

    def test_real_commons_licence(self) -> None:
        self.assertEqual(family("CC BY-SA 4.0"), "cc_by_sa")


class TestMalformed(unittest.TestCase):
    def test_unknown_and_empty(self) -> None:
        for value in ["", None, "   ", "all rights reserved", "proprietary", 42]:
            with self.subTest(value=value):
                self.assertFalse(is_cc0(value))
                self.assertEqual(decision(value)["family"], "unknown")

    def test_never_defaults_to_allowed(self) -> None:
        self.assertFalse(is_cc0(""))
        self.assertFalse(is_cc0(None))


if __name__ == "__main__":
    result = unittest.main(exit=False, verbosity=2).result
    sys.exit(0 if result.wasSuccessful() else 1)
