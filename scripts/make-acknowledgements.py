#!/usr/bin/env python3
"""Regenerate App/Talkey/Acknowledgements.txt from TalkeyKit's resolved packages.

Run after changing package versions (needs the packages checked out, e.g. after
`swift build` or an Xcode build):

    python3 scripts/make-acknowledgements.py
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KIT = ROOT / "Packages" / "TalkeyKit"
OUT = ROOT / "App" / "Talkey" / "Acknowledgements.txt"
CHECKOUT_DIRS = [KIT / ".build" / "checkouts", KIT / ".build" / "xcode" / "SourcePackages" / "checkouts"]
LICENSE_NAMES = ["LICENSE", "LICENSE.txt", "LICENSE.md", "LICENCE", "COPYING", "License.txt"]
# In Package.resolved but not linked into the app (only speech-swift's CLI target uses it).
NOT_LINKED = {"swift-sdk"}

MODELS = """\
Speech models (downloaded on your Mac from Hugging Face, not bundled with the app)

Parakeet TDT 0.6B v3 by NVIDIA, licensed under CC-BY-4.0
(https://creativecommons.org/licenses/by/4.0/). Converted to Core ML by FluidInference
(https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml).

Nemotron Speech Streaming EN 0.6B by NVIDIA, licensed under the NVIDIA Open Model License
(https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/).
Converted to Core ML by FluidInference
(https://huggingface.co/FluidInference/nemotron-speech-streaming-en-0.6b-coreml).

Qwen3-ASR 0.6B by Alibaba Qwen, licensed under Apache-2.0. 4-bit MLX conversion
(https://huggingface.co/aufklarer/Qwen3-ASR-0.6B-MLX-4bit).

Omnilingual ASR CTC 300M by Meta, licensed under Apache-2.0. 4-bit MLX conversion
(https://huggingface.co/aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit).

Silero VAD by the Silero Team, licensed under MIT (https://github.com/snakers4/silero-vad).
Converted to Core ML by FluidInference
(https://huggingface.co/FluidInference/silero-vad-coreml).
"""


def find_license(name: str) -> pathlib.Path | None:
    for base in CHECKOUT_DIRS:
        for lic in LICENSE_NAMES:
            path = base / name / lic
            if path.is_file():
                return path
    return None


def main() -> int:
    pins = json.loads((KIT / "Package.resolved").read_text())["pins"]
    parts = ["Talkey uses the following open source software.\n", MODELS]
    missing = []
    for pin in sorted(pins, key=lambda p: p["identity"]):
        name = pin["location"].rstrip("/").split("/")[-1].removesuffix(".git")
        if name in NOT_LINKED:
            continue
        lic = find_license(name)
        if lic is None:
            missing.append(name)
            continue
        version = pin["state"].get("version") or pin["state"]["revision"][:12]
        header = f"{name} {version}\n{pin['location'].removesuffix('.git')}"
        parts.append(f"{'=' * 72}\n{header}\n{'=' * 72}\n\n{lic.read_text(errors='replace').strip()}\n")
    if missing:
        print("No checkout or license file for: " + ", ".join(missing), file=sys.stderr)
        print("Build the package first (swift build in Packages/TalkeyKit).", file=sys.stderr)
        return 1
    OUT.write_text("\n".join(parts))
    print(f"Wrote {OUT.relative_to(ROOT)} ({len(pins) - len(NOT_LINKED)} packages)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
