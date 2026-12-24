---
name: swiftui
description: Build, refactor, or review SwiftUI with project-aware APIs, state, concurrency, navigation, accessibility, performance, and code quality. Use for SwiftUI implementation, migration, or review; consult Liquid Glass guidance when the project's SDK and deployment target support it.
license: MIT
metadata:
  sources:
    - https://github.com/Dimillian/Skills/tree/main/swiftui-liquid-glass
    - https://github.com/twostraws/swiftui-agent-skill
    - https://github.com/AvdLee/SwiftUI-Agent-Skill
    - https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass
---

# SwiftUI

Build and review SwiftUI as one integrated discipline: platform design, view
architecture, data flow, concurrency, navigation, accessibility, performance,
and testing. Prefer the newest APIs supported by the project's actual SDK and
deployment target. macOS 26/iOS 26 Liquid Glass is a focused path for projects
that target those SDKs; it is not a reason to raise a project's deployment
target or to assume an API is available. Verify availability and signatures in
the installed SDK or Apple's documentation before making an unstable API claim.
Do not recreate Liquid Glass with blur, opacity, gradients, or custom overlays.

Standard SwiftUI components, navigation, toolbars, tab bars, menus, sheets, and controls already adopt the current system appearance. Start by using those components as intended; add custom glass only when a custom functional control needs it.

Read the focused reference before acting:

| Request | Read |
| --- | --- |
| Compare a rendered UI with a reference, reproduce visual differences or verify E2E screenshots | [references/visual-parity.md](references/visual-parity.md) |
| Add, migrate, diagnose, or review Liquid Glass | [references/liquid-glass.md](references/liquid-glass.md) |
| Implement or review SwiftUI architecture, state, views, navigation, accessibility, performance, concurrency, tests, or pure Swift style | [references/twostraws.md](references/twostraws.md) (authoritative full rules) |
| State management and `@Observable` data flow | [references/state-management.md](references/state-management.md) |
| View composition, extraction, and diffing | [references/view-structure.md](references/view-structure.md) |
| Performance, invalidation, and `_logChanges()` | [references/performance-patterns.md](references/performance-patterns.md) |
| Lists, `ForEach` identity, and `Table` | [references/list-patterns.md](references/list-patterns.md) |
| Layout and `GeometryReader` alternatives | [references/layout-best-practices.md](references/layout-best-practices.md) |
| Sheets, navigation, and Inspector | [references/sheet-navigation-patterns.md](references/sheet-navigation-patterns.md) |
| Scroll views, scroll position, and geometry | [references/scroll-patterns.md](references/scroll-patterns.md) |
| Focus management | [references/focus-patterns.md](references/focus-patterns.md) |
| Animations (basics, transitions, advanced) | [references/animation-basics.md](references/animation-basics.md) · [animation-transitions.md](references/animation-transitions.md) · [animation-advanced.md](references/animation-advanced.md) |
| Accessibility patterns | [references/accessibility-patterns.md](references/accessibility-patterns.md) |
| Swift Charts and charts accessibility | [references/charts.md](references/charts.md) · [charts-accessibility.md](references/charts-accessibility.md) |
| Image loading and optimization | [references/image-optimization.md](references/image-optimization.md) |
| Text and localization | [references/text-patterns.md](references/text-patterns.md) · [localization.md](references/localization.md) |
| macOS scenes, windows, and views | [references/macos-scenes.md](references/macos-scenes.md) · [macos-window-styling.md](references/macos-window-styling.md) · [macos-views.md](references/macos-views.md) |
| Deprecated or soft-deprecated API handling | [references/latest-apis.md](references/latest-apis.md) · [soft-deprecation.md](references/soft-deprecation.md) |
| Previews | [references/previews.md](references/previews.md) |
| Instruments `.trace` recording or analysis | [references/trace-recording.md](references/trace-recording.md) · [trace-analysis.md](references/trace-analysis.md) |

Apple documentation and the
project's installed SDK are the source of truth whenever an API signature,
platform availability, or behavior may have changed. Topic references are
vendored snapshots from [AvdLee/SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill)
and [twostraws/swiftui-agent-skill](https://github.com/twostraws/swiftui-agent-skill);
use them as review guidance and verify current claims before relying on them.
The local Liquid Glass reference takes precedence for this repository's design
policy where the snapshots differ.

## First decisions

1. Identify the platform, deployment target, Swift/Xcode toolchain, and supported OS versions from the project configuration. Treat macOS 26 and iOS 26 as an option for new apps only when the installed SDK and product requirements support them.
2. Read [references/latest-apis.md](references/latest-apis.md) when the task touches availability, deprecation, migration, or a current API claim; otherwise load only the focused topic reference.
3. Preserve standard components before customizing. Inspect the rendered controls on the project’s actual target platforms.
4. Classify each candidate surface:
   - **functional layer (Chrome / Controls):** controls, navigation, toolbars, transient actions, floating utility controls, and other UI that acts on content. Liquid Glass (`.glassEffect()`, `.buttonStyle(.glass)`) is appropriate here.
   - **content layer (Surfaces / Cards):** reading, browsing, editing, data presentation, feed items, comments, code blocks, diffs, and ordinary cards. **Do not make content cards glass.** Use standard Materials (`.regularMaterial`, `.thinMaterial`) or grouped background colors framed by a system `.separator` border (`.strokeBorder(.separator, lineWidth: 1)`). Glass on content cards degrades text contrast, destroys syntax highlighting, creates muddy tint stacking, and hurts scroll performance.
5. Use a custom glass treatment only when a standard component cannot express the required interaction or hierarchy.

## Implementing Liquid Glass

Follow [references/liquid-glass.md](references/liquid-glass.md). The baseline is:

- Prefer `.buttonStyle(.glass)` or `.buttonStyle(.glassProminent)` for custom actions over applying `glassEffect` directly to a `Button`.
- For a custom functional surface, establish its size, padding, foreground style, and shape first, then apply `.glassEffect(_:in:)` last among modifiers that determine the glass bounds.
- Use `.regular` by default. Use `.clear` only when the content behind it still provides reliable contrast. Tint sparsely to communicate hierarchy or prominence, not decoration.
- Make a custom effect `.interactive()` only when its surface is directly interactive. A decorative glass view should not advertise interaction.
- Put nearby custom glass effects that need to blend, move together, or be rendered as a group inside `GlassEffectContainer`. Tune its spacing from the visual relationship; a larger value causes effects to start blending from farther apart.
- Add `glassEffectID`, `glassEffectTransition`, or `glassEffectUnion` only for a purposeful, animated hierarchy change within one `GlassEffectContainer` and one namespace. Do not add morphing for a static layout.
- Keep related shapes, spacing, and visual weight consistent. Favor system spacing and semantic fonts over fixed dimensions.

Use `#available(iOS 26, macOS 26, *)` only when the project supports earlier releases. Keep the fallback semantically and behaviorally equivalent, use standard platform materials where appropriate, and avoid duplicating business logic across branches.

## General SwiftUI standards

Follow [references/twostraws.md](references/twostraws.md) for modern APIs, view composition, state and concurrency, navigation, accessibility, performance, and code hygiene. In particular:

- Use the project's supported Swift concurrency model and modern SwiftUI APIs. Do not introduce UIKit or AppKit, third-party UI frameworks, or custom infrastructure unless the project or request requires it.
- Prefer `@Observable` models with explicit main-actor isolation when the project does not define main-actor default isolation. Keep state ownership local and private; pass shared observable state using SwiftUI’s current observation tools.
- Use `NavigationStack` or `NavigationSplitView`, typed `navigationDestination(for:)`, semantic `Label`s, `Button`s for actions, Dynamic Type, and meaningful accessibility labels.
- Respect Reduce Motion and accessibility settings. Ensure interactive controls have an adequate hit target; do not communicate meaning through color alone.
- Keep expensive work, transforms, filtering, and sorting outside `body`; use `task()` for asynchronous work that should cancel with the view. Avoid `AnyView`, unnecessary conditional view branches, and eager stacks for large scrollable collections.
- Keep views, actions, and types focused and test core logic outside views. Use `#Preview` and project-supported tests.

## Review workflow

Inspect the affected paths for correctness, accessibility, performance and platform fit. Review glass placement and motion when relevant. Verify changed behavior with appropriate builds, tests, previews and real interactions on the requested platforms. Include relevant appearance, Dynamic Type, input and Reduce Motion settings.

Lead with confirmed issues by impact. Give the location, user-visible effect and practical fix. State what was tested and which targets remain unverified.

## Correctness checklist

Use this as a focused correctness review. Treat an item as a confirmed bug
only when the project's deployment target, data flow, or observed behavior
supports the finding; compatibility and style choices need an explanation.
Performance optimizations beyond these checks are suggestions, not automatic
defects:

- [ ] `@State` properties are `private` when they are implementation-owned; verify intentional initialization and ownership before flagging visibility.
- [ ] `@Binding` appears where a child actually modifies parent state; use a value for read-only input.
- [ ] Passed values are not accidentally declared as `@State`; `@State` stores an owned value and does not track later parent input updates.
- [ ] For the project's supported Observation model, view-owned models use the wrapper that preserves ownership (`@State` for `@Observable`, `@StateObject` for legacy `ObservableObject`); injected models use the corresponding observation or binding form.
- [ ] `ForEach` uses stable identity for mutable or reordered collections; index-based identity is valid only when the collection and ordering are demonstrably fixed for the view's lifetime.
- [ ] `ForEach` and `List` branches preserve the intended row identity and shape; multiple child views are allowed when the API and semantics require them.
- [ ] Custom environment values do not create avoidable invalidation or unsafe action ownership; closures can be valid when the project intentionally models an action dependency.
- [ ] Custom `@Entry` defaults are cheap and stable for the value's semantics; do not allocate a new model, date, or identifier merely as a default.
- [ ] `.animation(_:value:)` includes the `value` parameter when an implicit animation is intended; use a transaction when broader animation is deliberate.
- [ ] `@FocusState` ownership and writes match the focusable view's lifecycle; avoid redundant gesture writes only when they cause a real focus loop.
- [ ] iOS 26+ APIs are gated with `#available` when the deployment target is earlier; provide an equivalent fallback where the product supports it.
- [ ] `import Charts` is present in files using chart types, and chart availability matches the target.
- [ ] Previews use self-contained mock data unless the project explicitly provides a safe deterministic preview dependency.

## Instruments trace workflow

When the user asks to record or analyze an Xcode Instruments `.trace` file, follow [references/trace-recording.md](references/trace-recording.md) and [references/trace-analysis.md](references/trace-analysis.md). The bundled scripts under `scripts/` are stdlib-only Python:

- `scripts/record_trace.py` wraps `xctrace record`, supports attach/launch/all-process targets, template selection, and a stop-file for agent-driven sessions.
- `scripts/analyze_trace.py` parses a trace and reports main-thread coverage, SwiftUI update causes, hitches, and hangs; `--fanin-for "<view>"` answers who invalidates a hot view.

Use `${SKILL_DIR}/scripts/...` as the script path. These workflows complement, not replace, code-level review.

## Sources

- [Apple: Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [Apple: Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)
- [Apple: Materials HIG](https://developer.apple.com/design/human-interface-guidelines/materials)
- [Dimillian/Skills: swiftui-liquid-glass](https://github.com/Dimillian/Skills/tree/main/swiftui-liquid-glass)
- [twostraws/swiftui-agent-skill](https://github.com/twostraws/swiftui-agent-skill) — authoritative review baseline vendored in [references/twostraws.md](references/twostraws.md) under MIT
- [AvdLee/SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill) — topic references and Instruments scripts vendored under MIT
