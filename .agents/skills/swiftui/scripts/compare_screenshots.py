# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow>=10"]
# ///
"""Compare two single-frame screenshots without resampling or editing them."""

import argparse
import json

from PIL import Image, ImageChops


def compare(reference, candidate):
    with Image.open(reference) as a, Image.open(candidate) as b:
        if a.size != b.size:
            return {"error": "size mismatch", "reference": a.size, "candidate": b.size}
        if any(getattr(image, "n_frames", 1) != 1 for image in (a, b)):
            return {"error": "use single-frame captures"}
        if a.info.get("icc_profile") != b.info.get("icc_profile"):
            return {"error": "color profile mismatch"}
        diff = ImageChops.difference(a.convert("RGBA"), b.convert("RGBA"))
        red, green, blue, alpha = diff.split()
        maximum = ImageChops.lighter(ImageChops.lighter(red, green), ImageChops.lighter(blue, alpha))
        total = a.width * a.height
        return {
            "size": a.size,
            "pixels": total,
            "changed": total - maximum.histogram()[0],
            "bounds": maximum.getbbox(),
        }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference")
    parser.add_argument("candidate")
    args = parser.parse_args()
    try:
        result = compare(args.reference, args.candidate)
    except (OSError, ValueError, Image.DecompressionBombError) as exc:
        parser.error(str(exc))
    print(json.dumps(result))
    raise SystemExit(2 if "error" in result else int(result["changed"] > 0))
