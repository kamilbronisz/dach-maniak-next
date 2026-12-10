# Apple Human Interface Guidelines: digest for the designer

What this is: a short, checkable digest of Apple's Human Interface Guidelines (HIG) for the `designer` agent.
Source: <https://developer.apple.com/design/human-interface-guidelines/> (read 2026-11-05; pages carry change logs up to October 2026, the Liquid Glass era).

Apple content is copyrighted: this is a paraphrased digest, follow the link for the full text.

This file adds to `.claude/skills/design-craft/SKILL.md` (cited as "design-craft §n"). It does not repeat it. Where the two disagree, the "Conflicts with design-craft" section at the end says which wins. DESIGN.md and PO decisions win over both.

Tags on each rule:
- **[Apple]**: applies only when the product ships on an Apple platform (iOS, iPadOS, macOS, watchOS, tvOS, visionOS).
- **[general]**: good practice on any platform, web and Android included.

Units: Apple sizes are in points (pt). On the web, 1 pt in the HIG maps to 1 CSS px. Bitmap assets ship at @2x/@3x on iOS, @2x on iPadOS and watchOS, @1x and @2x on macOS.

## When to read this

| Designer mode | Read |
|---|---|
| 1. Design system (DESIGN.md) | Color, Dark mode, Typography, Layout, Accessibility, Materials, Icons and SF Symbols, Motion. Platform differences if the product ships on Apple platforms. |
| 2. Per-change design.md | Layout, Accessibility, Writing, Icons; Platform differences for the target platform. |
| 3. Design QA | Accessibility (the numbers), Typography (sizes), Dark mode, Color. Use the tags to skip [Apple] rules on a web-only product. |
| 4. Brand mark / logo | App icons (first), Branding, Icons and SF Symbols (the trademark rule), Dark mode. Read with `docs/logo-design.md`. |

## App icons

The most important section for logo mode. The app icon is not the logo; it is the logo's symbol fitted to a system container. Build it from the symbol master in `brand/logo/`.

Canvas and format:
- **[Apple]** iOS, iPadOS and macOS: a 1024×1024 px square. watchOS: 1088×1088 px square. visionOS: 1024×1024 px square. tvOS: 800×480 px landscape rectangle. The system scales down to all smaller sizes.
- **[Apple]** Deliver square, unmasked artwork. The system applies the mask: rounded rectangle on iOS, iPadOS and macOS; circle on watchOS and visionOS. Never bake in the rounded corners or the circle; pre-masked art gives jagged edges and breaks the highlights.
- **[Apple]** The preferred format is a layered file built in Icon Composer (ships with Xcode): one background layer plus one or more foreground layers. A flat PNG is accepted, but then the system guesses the layers and only gives "glass" effects to large simple shapes.
- **[Apple]** Bring layers in as vectors (SVG or PDF); text converted to outlines. Use PNG only for mesh gradients and raster art. Colour spaces: sRGB, Gray Gamma 2.2, or Display P3.
- **[Apple]** The background is a solid colour or a gradient, full-bleed and opaque. Foreground shapes have crisp edges, not feathered ones.
- **[Apple]** Grid: the current HIG no longer prints a keyline grid on the page. It points to the production templates in Apple Design Resources. Use those, and keep primary content centred so the mask never cuts it (most critical in the circular watchOS and visionOS masks).

Design:
- **[general]** One idea, few shapes, simple background. You do not need to fill the canvas.
- **[general]** No text unless it is essential to the brand. A single-letter mnemonic is fine; words like "Play", "New" or a platform name are not. The app name already sits under the icon.
- **[general]** Prefer an illustration to a photo. Don't put screenshots or copies of standard UI controls in the icon.
- **[general]** Avoid very thin lines and sharp corners; they vanish at small sizes. Test at real small sizes (the logo kit already renders 64/32/16 px).
- **[Apple]** Don't paint your own highlights, drop shadows, bevels, blurs or glows. The system adds dynamic ones; static ones fight them. If you must, test in Icon Composer.
- **[Apple]** Don't depict Apple hardware.
- **[general]** Keep the icon the same across every platform the product ships on, so people don't think it is two apps.

Appearance variants:
- **[Apple]** iOS, iPadOS and macOS icons come in default, dark, clear (light and dark) and tinted (light and dark). Design at least default and dark; the system generates the rest if you don't.
- **[Apple]** Keep the same core shapes in every variant. Don't swap elements between variants.
- **[Apple]** Derive the dark icon from the light one. Use related colours, avoid very bright fills, and prefer a coloured background for contrast. Dark, clear and tinted icons look more subdued; check the mark is still recognisable.
- **[Apple]** watchOS: no pure black background (it disappears against the watch face); lighten it. visionOS: no shapes that try to look like holes; the system shadows make them stick out.
- **[Apple]** Alternate icons (user-selectable) each need their own dark, clear and tinted variants and pass App Review.

Check for logo mode: the logo-design kit exports "app icons". Before handing them over, confirm the Apple master is a square, unmasked 1024 px file with no baked-in corners, shadows or highlights, and that a dark variant exists.

Link: <https://developer.apple.com/design/human-interface-guidelines/app-icons>

## Branding

- **[general]** Branding defers to content. Don't spend screen space on an element that only shows the logo.
- **[general]** Don't repeat the logo across the app. People know which app they are in; use the space for content and controls.
- **[general]** The launch or splash screen is not a brand moment; it vanishes too fast. Put brand into a welcome or onboarding screen instead.
- **[general]** Use the accent colour sparingly: primary actions and status (badges, the selected tab). Matches design-craft §2. Apple adds: brand colour can live in the content layer rather than on the controls.
- **[general]** A brand font for headlines with the system font for body and captions is a good split. A brand font must stay legible at all sizes and support bold text and text scaling.
- **[general]** Express the brand through familiar components. If you restyle a component, keep its size, placement and behaviour standard.
- **[Apple]** No Apple trademarks in the app name or images.

Link: <https://developer.apple.com/design/human-interface-guidelines/branding>

## Color

- **[general]** One colour, one meaning. If the brand colour marks "interactive", don't also use it for plain text.
- **[general]** Every colour needs a light, a dark and an increased-contrast value. Define all three in DESIGN.md tokens.
- **[general]** Don't rely on colour alone; add a label or a shape. Red-green and blue-orange are the risky pairs. Same as design-craft §2.
- **[general]** Colours read differently in sun and in dim light, and across cultures (red is danger in some, luck in others). Test both lighting extremes.
- **[general]** To emphasise a primary action, colour the button's background, not just its label. Never colour the background of several controls on one screen.
- **[general]** Over colourful content or imagery, keep toolbars and tab bars monochrome, or pick an accent that clearly differs from the content.
- **[Apple]** Use semantic system colours (label, secondaryLabel, separator, systemBackground) by their purpose. Never use a separator colour for text or a label colour as a background. Never hard-code their values; Apple changes them between releases.
- **[Apple]** iOS backgrounds come in two ladders, "system" and "grouped", each primary → secondary → tertiary for nested levels. This is the same idea as design-craft §2's surface ladder.
- **[Apple]** macOS users can override your accent colour in System Settings. Don't make meaning depend on the exact accent hue.
- **[general]** Wide-gamut (Display P3) colours may clip or merge on sRGB screens; supply sRGB fallbacks when two colours are close.

Link: <https://developer.apple.com/design/human-interface-guidelines/color>

## Dark mode

Design-craft §2 already says: design dark on its own, don't invert. Apple adds:

- **[general]** Follow the system appearance by default. Apple advises against an in-app appearance switch (it makes people change two settings). Whether to offer one is a PO call.
- **[general]** The appearance can change while the app is open (Auto mode). Nothing may break on the switch.
- **[general]** Contrast floor 4.5:1 in both modes; aim for 7:1 for custom colours, especially small text.
- **[general]** Content images with a white background glow in dark mode; dim them slightly.
- **[general]** Some icons need a light-mode and a dark-mode version (an extra outline on one side, for example).
- **[Apple]** In dark mode iOS uses two background sets: "base" (dimmer, for what is behind) and "elevated" (lighter, for sheets and popovers in front). In dark UIs, raised surfaces get lighter, not shadowed.
- **[general]** Test dark mode with Increase Contrast and Reduce Transparency on, separately and together.
- **[Apple]** watchOS and visionOS have no dark mode setting; watchOS is dark already, visionOS adapts to the room.

Link: <https://developer.apple.com/design/human-interface-guidelines/dark-mode>

## Typography

- **[general]** Avoid thin weights (ultralight, thin, light) for UI text. Use regular, medium, semibold or bold. If a custom face is thin, go above the minimum sizes.
- **[general]** Few typefaces; Apple says the same as design-craft §1.
- **[general]** When the user enlarges text, keep the hierarchy and grow what matters. Not every label has to grow (tab titles may stay).
- **[general]** At large text sizes: switch side-by-side items to a stacked layout, reduce columns, wrap instead of truncating, keep the main item at the top.
- **[general]** Interface icons that carry meaning grow with the text.
- **[general]** Let people enlarge text to at least 200% (140% on watch).

Default and minimum text sizes (from Apple's accessibility table):

| Platform | Default body | Minimum |
|---|---|---|
| iOS, iPadOS | 17 pt | 11 pt |
| macOS | 13 pt | 10 pt |
| tvOS | 29 pt | 23 pt |
| visionOS | 17 pt | 12 pt |
| watchOS | 16 pt | 12 pt |

- **[Apple]** iOS text styles at the default size (size/leading in pt): Large Title 34/41, Title 1 28/34, Title 2 22/28, Title 3 20/25, Headline 17/22 semibold, Body 17/22, Callout 16/21, Subhead 15/20, Footnote 13/18, Caption 1 12/16, Caption 2 11/13. On native iOS, map DESIGN.md type tokens to these styles so Dynamic Type works.
- **[Apple]** macOS text styles: Large Title 26, Title 1 22, Title 2 17, Title 3 15, Headline 13 bold, Body 13, Callout 12, Subheadline 11, Footnote/Captions 10. macOS has no Dynamic Type.
- **[Apple]** System fonts: SF Pro (iOS, iPadOS, macOS, tvOS, visionOS), SF Compact (watchOS), New York (serif). Access them through the system API; never bundle them. Custom fonts must support Dynamic Type and Bold Text themselves.
- **[Apple]** In mockups using SF, apply Apple's per-size tracking table; the running system adjusts tracking automatically.

Link: <https://developer.apple.com/design/human-interface-guidelines/typography>

## Layout

- **[general]** Most important content at the top and on the leading side. Leading, not left: mirror the layout for right-to-left languages.
- **[general]** Alignment says "related"; indentation says "subordinate". Group with space first, then containers or separators (same order as design-craft §3).
- **[general]** Use progressive disclosure (menus, disclosure, a detail view) instead of showing every option.
- **[general]** Lay out by available space, not by device type or orientation. Apple's iOS terms: compact or regular width and height ("size classes").
- **[general]** When space changes, the same functions stay available; only how many are visible changes. Example: tab bar on narrow, sidebar on wide.
- **[general]** Respect safe areas (notches, camera housing, rounded corners, system bars). Never put controls under them.
- **[general]** Test the smallest and the largest layout first, with long translations and the largest text size.
- **[Apple]** macOS: no controls or critical information at the bottom edge of a window (windows get dragged below the screen).
- **[Apple]** tvOS: inset content 60 pt top and bottom, 80 pt left and right. Grids use 40 pt horizontal gaps and at least 100 pt vertical gaps.
- **[Apple]** visionOS: button centres at least 60 pt apart. watchOS: at most three icon buttons or two text buttons in a row.

Link: <https://developer.apple.com/design/human-interface-guidelines/layout>

## Accessibility

- **[general]** Contrast minimum: 4.5:1 for text up to 17 pt; 3:1 for 18 pt and up; Apple also accepts 3:1 for bold text at any size (WCAG does not; see Conflicts). If the default scheme misses this, an Increase Contrast scheme must meet it.
- **[general]** Check contrast in light and dark.

Hit targets (default / minimum):

| Platform | Default | Minimum |
|---|---|---|
| iOS, iPadOS | 44×44 pt | 28×28 pt |
| macOS | 28×28 pt | 20×20 pt |
| tvOS | 66×66 pt | 56×56 pt |
| visionOS | 60×60 pt | 28×28 pt |
| watchOS | 44×44 pt | 28×28 pt |

- **[general]** Spacing matters as much as size: about 12 pt around controls with a visible bezel, about 24 pt around the visible edge of borderless controls.
- **[general]** Every gesture has an on-screen alternative (a swipe-to-dismiss also has a button). Use the simplest gesture for frequent actions; no custom multi-finger gestures.
- **[general]** The whole app works with the keyboard alone. Don't override system shortcuts.
- **[general]** Avoid views that dismiss themselves on a timer; prefer an explicit close. (Design-craft §4 limits toasts; this adds: don't auto-dismiss anything the user must read.)
- **[general]** No autoplay of audio or video without visible controls. Captions or transcripts for spoken content.
- **[general]** Reduce Motion means: tighter springs (less bounce), no zoom or depth animation, fades instead of slides, no animating into or out of blur.
- **[general]** Pair sound cues with a visual cue (and haptics where available).
- **[general]** For destructive actions in a simplified mode (Apple's Assistive Access), confirm twice.
- **[Apple]** Every custom control has a VoiceOver label. Support Voice Control, Switch Control and Full Keyboard Access.

Link: <https://developer.apple.com/design/human-interface-guidelines/accessibility>

## Materials

- **[Apple]** Apple has two kinds: Liquid Glass (the floating layer for controls and navigation: tab bars, toolbars, sidebars) and standard materials (blur levels inside the content layer: ultra-thin, thin, regular, thick on iOS).
- **[Apple]** Never put Liquid Glass in the content layer. Use it sparingly on custom controls; standard components get it automatically.
- **[Apple]** Use the "regular" glass by default. Use "clear" only over rich media (photos, video); over bright media add a dark dimming layer of about 35% opacity.
- **[Apple]** Pick a material by its role, not by the colour it happens to give. Put vibrant (system) label colours on top of materials. Don't use quaternary labels on thin or ultra-thin materials (too little contrast).
- **[general]** Thicker (more opaque) surfaces for fine text; thinner ones only where seeing the background helps orientation.
- **[general]** Separate controls from content with a scroll-edge fade rather than a solid bar behind them (Apple's current pattern; optional on the web).

Link: <https://developer.apple.com/design/human-interface-guidelines/materials>

## Icons and SF Symbols

Interface icons (glyphs):
- **[general]** One simple, familiar metaphor per icon. All icons in a set share size, detail level, stroke weight and perspective.
- **[general]** Match icon stroke weight to the weight of the text next to it.
- **[general]** Centre icons optically, not geometrically (a download arrow sits visually low if centred by the box); bake the correction into the asset's padding.
- **[general]** Ship custom icons as SVG or PDF. Every icon-only control has a text label for screen readers.
- **[general]** Text inside an icon only when it is the meaning (a "B" for bold), and then localise it. Prefer gender-neutral figures.
- **[general]** Outline variants beside text and in toolbars; filled variants for selection and tab bars. A slash variant shows "unavailable".

SF Symbols:
- **[Apple]** On Apple platforms, use SF Symbols first; they match the system font in nine weights and three scales and adapt to dark mode and Dynamic Type.
- **[Apple]** Four rendering modes: monochrome, hierarchical (one colour, layered opacity), palette (one colour per layer), multicolor. Check the chosen mode is legible at the actual size.
- **[Apple]** Custom symbols start from an exported SF Symbols template and match its detail, weight and alignment.
- **[general]** Animate icons only to say something (state change, progress, "this happened"), and rarely.
- **Logo mode, hard rule [general]:** the SF Symbols licence forbids using symbols, or images confusingly similar to them, in app icons, logos or any trademark. Never build a brand mark from an SF Symbol. The same applies to any icon font whose licence excludes logo use.
- **[Apple]** macOS document icons: centre image is half the canvas, kept within a 10% margin (about 80% of the canvas used); nothing important in the top-right corner (the fold). Smallest size 16×16 px.

Links: <https://developer.apple.com/design/human-interface-guidelines/icons> · <https://developer.apple.com/design/human-interface-guidelines/sf-symbols>

## Motion

Design-craft §5 sets the timing and easing floor. Apple adds:

- **[general]** Motion is never the only carrier of information; pair it with text, sound or haptics.
- **[general]** Don't animate interactions that happen constantly; it costs attention every time.
- **[general]** Let people act during an animation; never make them wait for it to finish, especially if they see it often.
- **[general]** Feedback motion follows the gesture: what slides down to open slides up to close, not sideways.
- **[general]** Avoid slow sustained oscillation (around 0.2 Hz is the worst) and motion at the edge of vision.
- **[Apple]** visionOS: fade, then move, when relocating objects; never rotate the world; keep a stationary frame of reference.
- **[Apple]** Games: hold a steady 30–60 fps.

Link: <https://developer.apple.com/design/human-interface-guidelines/motion>

## Writing

Design-craft §6 covers verbs on buttons, errors and placeholders. Copy stays a PO call. Apple adds:

- **[general]** Set a voice once (who we talk to, how they should feel), then vary tone by situation: direct for a problem, lighter for a success.
- **[general]** Cut every word that isn't needed. Read it aloud.
- **[general]** Use possessives sparingly: "Favorites", not "Your Favorites". If used, use them consistently.
- **[general]** Label the steps of a multi-step flow consistently from start to end.
- **[general]** Settings labels describe what happens when the setting is on. To send someone to a setting, link to it; don't describe the path.
- **[general]** Describe gestures and inputs correctly for each device (tap, click, press).
- **[general]** Choose title case or sentence case and apply it everywhere. Design-craft §6 already picks sentence case.

Link: <https://developer.apple.com/design/human-interface-guidelines/writing>

## Platform differences

- **iOS [Apple]:** one or two hands, about 30 cm away, short sessions. Few controls on screen; put frequent controls in the lower and middle part of the screen, within thumb reach. Must handle Dark Mode, Dynamic Type and rotation.
- **iPadOS [Apple]:** large screen, up to about 1 m away; touch, keyboard, trackpad and Pencil, often mixed. Fewer modal and full-screen transitions; resizable windows and multitasking, so size classes change at runtime.
- **macOS [Apple]:** keyboard and pointer first; dense but comfortable. Every command is in the menu bar; keyboard shortcuts for frequent actions; windows resize and go full screen; users can set accent colour and fonts. Smaller controls (28 pt default). Touch, where present, is brief and gets larger hit areas without changing the visual density.
- **watchOS [Apple]:** glances under a minute. One screen, one task; shallow navigation with the Digital Crown; complications and notifications carry most of the value. Circular app icon, no black icon background. Avoid full-screen colour on views that stay on long.
- **visionOS [Apple]:** windows in space on glass that shows the room; no dark mode. Keep content in the field of view and horizontal, 60 pt targets with centres 60 pt apart, little motion in the periphery, bold text when not on a surface. Circular, layered 3D app icon.
- **tvOS [Apple]:** viewed from the couch; focus-based, with 60/80 pt safe-area insets. Focus is shown by scaling and motion, never by colour alone.
- **Web [general]:** the HIG has no web section. Apply the [general] rules here, and design-craft §9 with the pinned Web Interface Guidelines for web specifics. For a web app installed on iOS (home-screen icon), the App icons rules on simplicity, no text and no baked-in effects still apply. Don't imitate Apple chrome (glass bars, SF Symbols) on the web.
- **Android [general]:** not covered by the HIG. Use only the [general] rules and follow Material guidance for platform specifics.

## Conflicts with design-craft

| Topic | design-craft | Apple HIG | What to do |
|---|---|---|---|
| Glass | §7 lists glassmorphism as a slop tell. | Liquid Glass is the standard control layer on current Apple platforms. | On native Apple apps, system components bring glass; accept it, and never add glass to the content layer. On web and Android, §7 stands: no hand-made glass. |
| Line height | §1: body line height 1.45–1.6. | iOS Body 17/22 pt (about 1.3); macOS Body 13/16 (about 1.23). | Native Apple UI text uses the system text styles. Long reading text (Read mode) and all web text keep §1. |
| Smallest text | §1: nothing under 11 px; dense text at least 13 px. | macOS minimum 10 pt (footnotes and captions are 10 pt). | Native macOS may use the 10 pt system styles. Everywhere else §1 stands. |
| Type scale | §1: fixed 1.125–1.2 ratio, at most five sizes per screen. | iOS defines 11 text styles that are not a fixed ratio. | Native Apple: map tokens to system styles (Dynamic Type needs them); the five-per-screen limit still applies. |
| Font choice | §1: avoid default model faces when the choice is free. | Prefer the system font (SF) for body and small text. | Not a real conflict: on native Apple, SF for body is the right default; a brand face goes in headlines only. |
| Pointer targets | §3: 24×24 minimum on pointer-only UI. | macOS default 28×28, minimum 20×20. | Keep 24×24 minimum for custom controls; standard macOS controls may be smaller. |
| Bold text contrast | §2: 3:1 only for large text (WCAG). | 3:1 for bold text at any size. | Keep WCAG: bold text below 14 pt (about 18.7 px) still needs 4.5:1. |
| Emoji and exclamation marks | §6/§7: emoji in place of icons is slop. | Branding allows occasional exclamation marks and emoji as voice. | Both can hold: emoji never replace icons; their use in copy is a PO call. |
| In-app theme switch | Silent. | Advises against an app-specific appearance setting. | Default to following the system; ask the PO before adding a toggle. |

Additions design-craft does not have: 7:1 target for custom small text; 12/24 pt spacing around targets; no timed auto-dismiss of content to read; platform target sizes (tvOS 66, visionOS 60); icon optical centring; the SF Symbols logo ban; the whole App icons section.
