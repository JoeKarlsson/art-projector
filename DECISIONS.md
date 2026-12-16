# Decisions

- **2026-11-28, Joe: loops must float.** The subject sits in pure black with black on every side
  and never touches the frame edge, like the betta and the moon jellies. The NASA Sun loop was
  rejected: its disc and close-ups fill or cut the frame, so on the wall it "looks like a box".
  Frame-filling clips (the Sun, flames) fail this test.
- **2026-11-28, Joe: real footage only** (no AI-generated video, ever), sourced with yt-dlp or
  free stock; YouTube is fine.
- **2026-11-28, Joe: the loop set.** Keep betta, moon jellies, confetti, and add goldfish,
  goldfish 2, blue betta, lionfish and koi school (review page round 1). Not picked, so removed:
  candle, sparks, rising smoke, flames; comb jelly and incense smoke not added.
- **2026-11-28, Joe: the app is also the Roku screensaver** (loops on idle, offline).
- **2026-11-29, Joe: app icon B,** the two bettas nose to nose from the blue-betta loop, on black
  with a thin "ART PROJECTOR" title (picked over red betta, moon jellies and goldfish).
- **2026-11-29, Joe: four more loops ("lgtm" to my pick from 12 candidates):** orange ink plume,
  lightning storm, embers, paint swirl. Paint swirl fills the frame, an accepted exception to
  "floats in black". Not added: the other ink shots (touch an edge), both northern lights (sky
  not black), red smoke, and the colored particles and neon waves (computer-made, not filmed).
- **2026-11-30, Joe: office dashboard option A** ("lgtm"): a Projector tile in Quick Actions plus an
  ART PROJECTOR section shown only while it is on: previous/pause/next, Shuffle/Drift/Black, and all
  12 loops as picture tiles like Quick Play (picked over a compact controls-only version).
- **2026-11-30, Joe: options panel A** (side panel like Roku's Settings, big type), opened with Down
  (Roku keeps the star key): Loop by name, Start with (random or last), Brightness, Size, Auto-rotate,
  Rotate every. Picked over a compact card at the bottom left.
- **2026-11-30, Joe: loops change with a fade through black, 1 s out and 1 s in (B)**, over a hard cut, a
  0.5 s fade and a slow 2 s fade.
- **2026-11-30, Joe: loop sounds** (picked by ear on a listening page): Lightning = BBC NHU05032133 "Heavy
  rain with thunder" (A2); Embers = BBC NHU05008080 "small fire, some loud cracks" (B1). The first
  try, a forest-clearing storm chosen from its description, was "bug sounds and outdoor sounds".
- **2026-11-30, Joe: everything on the wall is passive.** Nothing that needs a hand on it to look right
  ("they should be passive, not things I'm like actively scrolling on"). A generated visual only counts
  if it runs unattended, and on the Roku it would be a pre-rendered loop anyway; audio-reactive ones
  like MilkDrop are out because they only look right reacting to live music.
- **2026-11-30, Joe: pink round picks** (review page `.mockups/pink-ideas`): 1A plasma globe (Relaxation Time,
  4K), 1C fireworks on a black sky, 1D flower hat jellies, 2D mood pairing (starting a loop sets the office
  lights to match), and three generated loops: 3A pink fluid (WebGL-Fluid-Simulation), 3B pink digital rain
  (Rezmason/matrix) and 3D pink strange attractor. Not picked: 1B, 1E-1J, 2A-2C, 2E-2F, 3C.
- **2026-11-30, Joe: computer-made loops are allowed again** when they run unattended and suit the black
  (reverses the 11-29 "colored particles and neon waves (computer-made, not filmed)" call). No AI-generated
  video still stands.
- **2026-11-30, Joe: tinting by restart is fine.** The Roku can't recolor video live, so a tint is a separate
  pre-rendered copy, and switching to it may restart the loop.
- **2026-11-30, Joe: the projector never sets the lights** (drops 2D mood pairing). Instead a **Color** option:
  set it by hand (a fixed color, or the loop's own colors) or have it **follow the lights**. Both are options
  in the app's options panel. The Roku can't tint video live, so each color is a pre-rendered copy and
  changing it restarts the loop through the fade.
- **2026-12-14, Joe: Home Assistant dims the room lights when the projector powers on** so the projection
  is easier to see (only lights already on). The app itself still never sets the lights; this lives in the
  Home Assistant automation.
- **2026-12-16, Joe: the app runs without Home Assistant.** Loops listed in `loops.txt` are built into the app
  at deploy time, from any web server the Roku can reach, so a fresh install plays with just the remote.
  Home Assistant and Immich are optional add-ons; a playlist Home Assistant sends still takes over.
- **2026-11-30, Joe: keep the color copies** over a live filter. The Roku can't filter video (verified: the
  Video node's blend colors only tint the trick-play bar; an overlay lifts the black), so each color is a
  pre-rendered copy (`tools/tint.sh`, about 250 MB each). Not chosen: an HDMI box with mpv shaders, or
  drawing the generated loops natively.
- **2026-11-30, Joe: the six finished loops look good** (review page section 5): plasma globe, fireworks,
  flower hat jellies, fluid, digital rain and attractor go on the projector as rendered, with six color copies
  each (except plasma globe) plus copies of moon jellies and lightning.
- **2026-11-30, Joe: picking a loop by hand is instant; only automatic changes fade.** Remote Left/Right, the
  options panel's Loop row, a hand-picked Color and a Home Assistant tap cut to black and show the loop as soon
  as it plays. Auto-rotate, a loop ending and Follow lights keep the 1 s fade out and in (the 11-30 option B).
- **2026-11-30, Joe: a Flip option** in the options panel turns the whole picture upside down (video and the
  panel itself) for a projector mounted upside down. Checked on the wall: the digital rain fell upward.
- **2026-12-01, Joe: no Flip option** (reverses the 11-30 Flip). The Roku draws video on its own layer that
  ignores rotation, so Flip turned only the panel and the black, not the loop ("it's confusing"). An upside-down
  projector uses the projector's built-in projection setting instead. Not chosen: upside-down copies of every loop.
