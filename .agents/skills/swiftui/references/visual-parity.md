# Visual parity

Keep the approved reference unchanged. Use the same target, OS, viewport, scale, color space, theme, text size, locale, data and interaction state for both captures. Stabilize clocks and animation phases in the fixture. Reproduce the baseline twice when the renderer may vary. Record unsupported conditions and any agreed tolerances before comparing.

Run the project's E2E flow to reach each relevant state and capture the actual rendering. For comparable 8-bit screenshots, run this read-only check from the skill directory.

```sh
uv run scripts/compare_screenshots.py reference.png candidate.png
```

The [comparator](../scripts/compare_screenshots.py) counts pixels with any decoded RGBA difference. Bounds use left, top, right and bottom, with right and bottom excluded. Exit 0 means equal pixels, 1 means a difference, and 2 means the inputs could not be compared. Recapture mismatched inputs. Keep the full images and raw result even when a project permits masks or tolerances.

Inspect differences at native scale. Fix the earliest cause in the rendering path, then replay the same steps and check nearby states. Repeat the affected interactions and check accessibility. Report each target, state, evidence path, remaining discrepancy and verification gap. Matching stills alone cannot establish motion, hit testing or device behavior.

Based on Lauren Tan's [Visual Parity](https://github.com/cursor/plugins/blob/21fd23b108e61ccfbc99f48a07a3168dbec8e052/pstack/skills/poteto-mode/playbooks/visual-parity.md).
