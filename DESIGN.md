# DESIGN.md: Art Projector

How the Art Projector looks on the wall, written for agents. Every value below is read from the code and names its file. `DECISIONS.md` outranks this file; when they disagree, DECISIONS.md wins and this file gets fixed.

## 1. Overview

A Roku app that throws real footage onto a wall: a subject (a betta, moon jellies, lightning) floating on pure black, with nothing around it. The screen is a fixed 1920×1080 Roku SceneGraph canvas (`ui_resolutions=fhd` in `roku/manifest`), shown by a TV or a projector. The only on-screen UI is a side options panel opened with the remote's Down button; the rest of the time the wall shows the loop and nothing else.

It is not an app with menus, a home screen, logos, clocks or captions. The black is the frame: on a projector, black is no light at all, so anything not black shows up as a lit box on the wall.

## 2. Colors

| Name | Hex | Role | Source |
|---|---|---|---|
| Wall black | `#000000` | Scene background, splash, fader, dimmer, the color under every loop | `roku/components/MainScene.xml`, `roku/manifest` (`splash_color`) |
| Panel | `#0C0A10` at alpha `E6` (90%) | Options panel background, full height, 640 px wide | `MainScene.xml` |
| Highlight | `#F0F0F0` | Selected row bar in the options panel | `MainScene.xml` |
| Text | `#FFFFFF` | Panel title, row labels, now-playing title | `MainScene.xml`, `MainScene.brs` (`drawOptions`) |
| Text on highlight | `#000000` | Selected row's name and value | `MainScene.brs` (`drawOptions`) |
| Secondary text | `#FFFFFF` at alpha `B0` (69%) | Now-playing artist | `MainScene.xml` |
| Hint text | `#FFFFFF` at alpha `8C` (55%) | Key hint at the bottom of the panel | `MainScene.xml` |
| Inactive row | `#FFFFFF` at alpha `59` (35%) | "Rotate every" while Auto-rotate is Off | `MainScene.brs` (`drawOptions`) |
| Now-playing backdrop | `#101018` | Default background of the `nowplaying` scene when no `color=` is sent | `MainScene.brs` (`showNowPlaying`) |

**Tint colors** (the Color option's pre-rendered copies; `tools/tint.sh` maps black to black, a dark-mid gray to the color, white to a light tint of it):

| Tint | Hex | Hue used to match the room lights (`MainScene.brs`, `m.tints`) |
|---|---|---|
| pink | `#FF4FD8` | 313 |
| violet | `#C524FF` | 282 |
| blue | `#4A7BFF` | 224 |
| cyan | `#00DCFF` | 188 |
| red | `#FF1E2E` | 356 |
| amber | `#FFAA28` | 36 |

**Drift palettes** (`scene=drift`, `MainScene.brs`, `m.palettes`; the last color repeats an earlier one so the loop wraps smoothly):

| Palette | Colors |
|---|---|
| vaporwave (default) | `#FF71CE` `#B967FF` `#01CDFE` `#05FFA1` `#B967FF` |
| chinatown | `#8B0000` `#C41E3A` `#FF8C00` `#FFD700` `#C41E3A` |
| sunset | `#2B1055` `#7597DE` `#FF6F61` `#FFB347` `#7597DE` |
| ocean | `#001F3F` `#0074D9` `#39CCCC` `#0B486B` `#0074D9` |
| ember | `#1A0000` `#5C0A00` `#B22222` `#FF4500` `#5C0A00` |

Accent rationing: there is no UI accent. Color on the wall comes only from the footage (or the tint the viewer picked); the panel is black, white and one light-gray bar.

## 3. Typography

All text uses the Roku system font; no font files ship with the app (`makeFont` in `roku/components/MainScene.brs` uses `font:BoldSystemFontFile` and `font:SystemFontFile`). Sizes are in pixels on the 1920×1080 canvas.

| Role | Font | Size | Weight | Line height | Where used |
|---|---|---|---|---|---|
| Now-playing title | Roku system | 64 | Bold | Roku default; max 2 lines, wraps in an 820×160 box | `nowplaying` scene |
| Now-playing artist | Roku system | 44 | Bold | Roku default; one line, 820×80 box | `nowplaying` scene |
| Panel title "Art Projector" | Roku system | 44 | Regular | Roku default | Options panel, top |
| Option rows (name left, value right) | Roku system | 38 | Regular | Row is 96 px tall, text vertically centered | Options panel |
| Key hint | Roku system | 24 | Regular | Roku default | Options panel, bottom |

The selected row's value is wrapped in arrows, `<  Value  >`, to show Left/Right changes it (`drawOptions`). Loop names come from the saved `names=` list, hyphens turned to spaces and each word capitalized (`loopName`: `moon-jellies` shows as "Moon Jellies").

## 4. Layout

Fixed canvas, 1920×1080, origin top left (`MainScene.xml`); see Responsive behavior for other screens.

- **Video:** full canvas, 1920×1080, centered. The Size option scales it to 100, 90, 75, 60 or 50% and re-centers it (`applySize`). The black around a smaller picture is the scene background.
- **Image scene:** a photo fitted (`scaleToFit`) into a box, default 1400×900 centered; `x= y= w= h=` move it (`showImage`).
- **Now playing:** album art 700×700 at (160, 190); title at (960, 420), 820 wide; artist at (960, 590), 820 wide (`MainScene.xml`).
- **Options panel:** a 640×1080 column on the left edge. Title at (60, 70). Rows start at y = 170, each 96 tall; labels at x = 60, 520 wide, the name left-aligned and the value right-aligned in the same box. Hint at (60, 980), 560 wide (`MainScene.xml`, `setupOptions`, `drawOptions`).
- **Spacing scale:** none as tokens; the panel works on a 60 px left inset and a 96 px row.

Stacking order, bottom to top (`MainScene.xml`): background, video, image frame, now playing, dimmer (Brightness), fader (loop changes), options panel. The panel sits above the dimmer and fader, so it stays readable at 25% brightness and during a fade.

## 5. Responsive behavior

There is no web page or window: the app runs only on a Roku, so breakpoints, phone widths, 2560 px and touch don't apply.

- **Screen size**: the manifest declares only `ui_resolutions=fhd` (`roku/manifest`), so every layout value is in 1920×1080 canvas pixels and the Roku OS scales the whole canvas to the TV or projector's output (down on a 720p device, up on a 4K one). No code reads the display size.
- **Video fit**: the Video node is given the full 1920×1080 canvas (`MainScene.xml:10`); the Size option shrinks and re-centers it (`applySize`, `MainScene.brs`). The code sets no display mode, so the Roku Video node's default applies (footage keeps its aspect ratio), and anything the picture doesn't cover is the black background.
- **Images**: the image scene's `Poster` uses `loadDisplayMode="scaleToFit"` in a 1400×900 box, so photos letterbox in black instead of cropping.
- **Input**: the Roku remote only (arrows, OK, play/pause, Back, the options key; `onKeyEvent` in `MainScene.brs`); no touch or pointer.

## 6. Shapes and depth

No corner radii, borders or shadows anywhere: every element is a plain `Rectangle`, `Poster` or `Label` (`MainScene.xml`). Depth is only the panel's 90% black over the picture.

## 7. Components

Input is the Roku remote, so there is no hover. "Focus" is the highlighted row.

### Options panel row

| Variant | Rest | Hover | Pressed | Focus (selected) | Disabled |
|---|---|---|---|---|---|
| Setting row (Color, Start with, Brightness, Size, Auto-rotate, Sound) | White name left, white value right, on the panel | n/a (remote) | not styled: Left/Right change the value at once | `#F0F0F0` bar behind the row, text turns black, value shows `<  Value  >` | n/a |
| Loop row | White "Loop", current loop name (or "Not playing") | n/a | not styled: Left/Right step to the next/previous loop | Same bar; arrows only while a loop plays | "Not playing" without arrows when no loop plays |
| Rotate every | Same as a setting row | n/a | not styled | Same bar, black text | Text at 35% white while Auto-rotate is Off; still selectable and changeable |

The panel opens with Down (or the options key where Roku passes it through), closes with Back or the options key, and hides itself 10 s after the last key press (`optionsTimer` in `MainScene.xml`). Every change saves to the Roku's registry at once.

### Scenes

| Scene | What shows | Source |
|---|---|---|
| `shuffle` / `video` | Full-screen muted loop on black (Sound option unmutes loops that have audio) | `playUrl`, `startPendingPlay` |
| `color` | Solid color (default black) | `showColor` |
| `drift` | Background cycling through a palette, 20 s per color by default | `showDrift` |
| `image` | Photo fitted into a frame box on black | `showImage` |
| `nowplaying` | Album art left, title and artist right, on `#101018` or `color=` | `showNowPlaying` |

### Loading and error states

| State | Behavior | Source |
|---|---|---|
| Loop loading | Screen held black by the fader until the video reports `playing` | `playUrl`, `onVideoState` |
| Loop fails | Stays black; retried after 5 s, never skipped | `retryTimer`, `onVideoState` |
| No saved playlist | Falls back to the ocean drift | `showShuffle` |
| Image fails to load | not styled (the frame stays empty on black) | `showImage` |

## 8. Motion

| What | Duration | Easing | Source |
|---|---|---|---|
| Automatic loop change (auto-rotate, loop ends, Follow lights) | 1 s fade to black, then 1 s fade in once the new loop plays | linear | `fadeOut` / `fadeIn` in `MainScene.xml` |
| Loop picked by hand (remote, panel, Home Assistant, hand-picked Color) | Instant cut to black, shows the moment it plays | none | `playUrl(..., fade=false)` |
| Drift | Seconds per color × number of colors, repeating | linear | `drift` animation, `showDrift` |
| Options panel | Appears and disappears instantly | none | `showOptions` / `hideOptions` |
| Highlight bar | Jumps to the new row instantly | none | `drawOptions` |

Nothing else animates. There is no reduced-motion handling; the motion is the content.

## 9. Do's and don'ts

From `DECISIONS.md`:

- **Do** make loops float: the subject sits in pure black and never touches the frame edge (2026-11-28). Frame-filling clips like the NASA Sun or flames fail. Paint swirl is the one accepted exception (2026-11-29).
- **Don't** use AI-generated video, ever (2026-11-28). Computer-made loops are allowed again when they run unattended and suit the black (2026-11-30, reversing 2026-11-29).
- **Do** keep everything on the wall passive: nothing that needs a hand on it to look right; no audio-reactive visuals like MilkDrop (2026-11-30).
- **Do** fade automatic changes through black, 1 s out and 1 s in (option B, 2026-11-30); **don't** fade a loop picked by hand, it cuts (2026-11-30).
- **Do** keep the options panel as a side panel like Roku's Settings, big type, opened with Down (option A, 2026-11-30).
- **Don't** set the room lights from the projector (2026-11-30, drops 2D mood pairing). The Color option follows the lights instead.
- **Do** keep color as pre-rendered copies (`tools/tint.sh`), not a live filter: the Roku can't filter video, and an overlay lifts the black (2026-11-30). Switching color may restart the loop (2026-11-30).
- **Don't** add a Flip option: Roku draws video on its own layer that ignores rotation (2026-12-01, reversing 2026-11-30). An upside-down projector uses its own projection setting.
- App icon is B, the two bettas nose to nose on black with a thin "ART PROJECTOR" title (2026-11-29).

Patterns the code avoids on purpose: no on-screen logo, clock, title card or progress bar over a loop; Roku's built-in video UI is off (`enableUI="false"`); no gray: the background under video is always forced back to black (`startPendingPlay`).

## 10. Example prompts

1. "Add a 'Fade' row to the Art Projector options panel: same as the other setting rows (Roku system font 38 regular, name left at x 60, value right in a 520 px box, 96 px row), choices Off / 1 s / 2 s, saved to the `art-projector` registry section like the other rows; the selected row gets the `#F0F0F0` bar and black text."
2. "Add a 'dusk' drift palette to `m.palettes` in `MainScene.brs`: five hex colors, the last repeating an earlier one so the loop wraps; keep the darkest color close to `#000000` so the wall doesn't glow at night."
3. "Add a seventh tint, green, to the Color option: a hex in `tools/tint.sh`'s `hex_of`, a hue entry in `m.tints`, a 'Green' choice in the Color row, and update the `variants=` order in the README (six ids per tinted loop becomes seven)."

## 11. Known gaps

- The now-playing scene's title and artist are always white; a light `color=` backdrop makes them unreadable. No contrast check.
- The Size option scales only video, not the image or now-playing scenes.
- Options panel text sits 60 px from the left edge; not checked against Roku's title-safe area on a TV with overscan (projectors usually show the full canvas).
- Pressed state for panel rows: not styled (changes apply instantly).
- Image load failure: not styled.
- Line heights are Roku's defaults; no explicit values in the code.
- No reduced-motion handling (Roku has no system setting the app reads).
