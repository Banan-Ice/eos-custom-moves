#!/usr/bin/env python3
r"""Build a parameter-free SkyTemple .skypatch from EditStatusMechanics.skypatch.

Usage (Windows PowerShell):
    python build_status_preset.py
    python build_status_preset.py .\status_settings.json
    python build_status_preset.py .\status_settings.json .\EditStatusMechanics.skypatch

Values of -1 leave the original ROM fields untouched. Values may be specified
as integers or strings like "0x100". The script does NOT edit any ROM.
"""
import json
import re
import sys
import zipfile
from pathlib import Path
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
PARAM_PATTERN = re.compile(r"\b[A-Z][A-Z0-9_]*\b")


def as_int(value):
    if isinstance(value, bool):
        raise ValueError("Boolean values are not accepted")
    if isinstance(value, int):
        return value
    if isinstance(value, str):
        return int(value, 0)
    raise ValueError(f"Not an integer: {value!r}")


def build(settings_file, patch_file):
    settings = json.loads(settings_file.read_text(encoding="utf-8"))
    if not isinstance(settings, dict):
        raise ValueError("Settings must be a JSON object mapping names to values")

    with zipfile.ZipFile(patch_file, "r") as z:
        source_files = {name: z.read(name) for name in z.namelist() if not name.endswith("/")}

    root = ET.fromstring(source_files["config.xml"])
    patch = root.find(".//Patch[@id='EditStatusMechanics']")
    if patch is None:
        raise RuntimeError("Not an EditStatusMechanics patch")
    params_element = patch.find("Parameters")
    if params_element is None:
        raise RuntimeError("Missing Parameters section")
    definitions = {p.attrib["name"]: p.attrib for p in params_element.findall("Param")}

    unknown = sorted(set(settings) - set(definitions))
    if unknown:
        raise ValueError("Unknown parameter(s): " + ", ".join(unknown))

    values = {}
    for key, definition in definitions.items():
        value = as_int(settings.get(key, -1))
        lo, hi = int(definition["min"]), int(definition["max"])
        if not lo <= value <= hi:
            raise ValueError(f"{key}={value} is outside allowed range {lo}..{hi}")
        values[key] = value

    # Every reference to a parameter in ARMIPS is replaced with a literal.
    # The code's existing '.if VALUE != -1' logic remains intact.
    asm = source_files["asm_patches/patch_ov10.asm"].decode("utf-8")
    found = {name for name in values if re.search(r"\b" + re.escape(name) + r"\b", asm)}
    missing = set(values) - found
    if missing:
        raise RuntimeError("Parameter(s) missing from ARMIPS: " + ", ".join(sorted(missing)))
    asm = PARAM_PATTERN.sub(lambda m: str(values[m.group(0)]) if m.group(0) in values else m.group(0), asm)
    source_files["asm_patches/patch_ov10.asm"] = asm.encode("utf-8")

    # Give this preset its own patch ID, so it can coexist with the original.
    patch_id = "EditStatusMechanicsPreset"
    patch.set("id", patch_id)
    params_element.clear()  # <Parameters />: no 176-field dialog
    source_files["config.xml"] = ET.tostring(root, encoding="utf-8", xml_declaration=True)

    handler = source_files["patch.py"].decode("utf-8")
    handler = handler.replace('return "EditStatusMechanics"', f'return "{patch_id}"')
    handler = handler.replace('return "1.0.0"', 'return "1.0.1"')
    if f'return "{patch_id}"' not in handler:
        raise RuntimeError("Unable to rename patch handler")
    source_files["patch.py"] = handler.encode("utf-8")

    output = HERE / (patch_id + ".skypatch")
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as z:
        for name, content in source_files.items():
            z.writestr(name, content)

    changed = {k: v for k, v in values.items() if v != -1}
    print(f"Created {output}")
    print(f"{len(changed)} settings overridden; {len(values)-len(changed)} left unchanged.")
    for key, val in changed.items():
        print(f"  {key} = {val}")
    print("Copy this .skypatch into the SkyTemple patches folder, then apply it.")
    return output


if __name__ == "__main__":
    try:
        config_path = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "status_settings.json"
        patch_path = Path(sys.argv[2]) if len(sys.argv) > 2 else HERE / "EditStatusMechanics.skypatch"
        build(config_path, patch_path)
    except (ValueError, KeyError, RuntimeError, FileNotFoundError, zipfile.BadZipFile) as exc:
        raise SystemExit(f"ERROR: {exc}")
