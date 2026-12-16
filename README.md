# Art Projector

A Roku app that turns a Roku TV or projector into an ambient display: video loops floating on black, slow color drifts, solid photo backdrops and now-playing art, picked by the remote or by Home Assistant.

<img src="docs/ceiling-jellies.gif" width="300" alt="Moon jellies drifting across an office ceiling at night, projected by Art Projector, in pink to match the room's lights">

## Quick start

You need a Roku TV or projector in developer mode, some video loops on a web server the Roku can reach (a NAS share, [Immich](https://immich.app), or `python3 -m http.server` in a folder of MP4s), and Python 3 on the machine you deploy from. Home Assistant is optional.

1. Turn on developer mode on the Roku (remote: Home ×3, Up ×2, Right, Left, Right, Left, Right) and set its password.
2. Add the two channel icons, which aren't in the repo: `roku/images/icon_fhd.png` (540×405) and `roku/images/icon_hd.png` (290×218).
3. List your loops: `cp loops.example.txt loops.txt`, then one `name url` line per loop.
4. Sideload it:

```bash
ROKU_HOST=<roku ip> ROKU_DEV_PASSWORD=<dev password> ./deploy.sh
```

Or put those lines in `.env.local` (gitignored) and run `./deploy.sh`.

Open Art Projector from the Roku home screen: it plays your loops, and the remote does the rest. `deploy.sh` writes the loops (and the Immich address, if you set `IMMICH_URL`) into `roku/components/Config.brs` (gitignored), zips `roku/` and installs it. Change `loops.txt` and run it again to update.

### With Home Assistant

Home Assistant can start scenes, pick loops and follow your lights over Roku's External Control Protocol (below). With `IMMICH_URL=http://<immich>:2283` set, it sends loops as Immich asset ids plus an album share key, and a playlist it sends replaces the built-in one.

## Usage

### Scenes

Send a scene over Roku's External Control Protocol (port 8060):

```bash
curl -X POST "http://<roku>:8060/launch/dev?scene=drift&palette=vaporwave"   # starts the app
curl -X POST "http://<roku>:8060/input?scene=color&color=000000"             # app already open
```

| scene | params | what it shows |
|-------|--------|---------------|
| `color` | `color=RRGGBB` | solid backdrop |
| `drift` | `palette=vaporwave\|chinatown\|sunset\|ocean\|ember` or `colors=RRGGBB.RRGGBB...`, `seconds=` per color | slow loop through colors |
| `video` | `asset=<Immich id>&key=<share key>` or `url=` (curl only) | full-screen muted loop |
| `image` | `asset=&key=` or `url=`, `x= y= w= h=` | a photo fitted into a frame box (default 1400×900, centered) |
| `shuffle` | the built-in loops from `loops.txt`, or the saved `playlist=<id>.<id>`, `names=<name>.<name>`, `tinted=`/`variants=` (color copies) and `key=` any earlier command carried | a random (or the last) loop, repeated until you pick another (auto-rotate moves on on a timer); also the Roku screensaver |
| `nowplaying` | `art=`, `title=`, `artist=`, `color=` | album art with track info |

Any command can also carry `tinted=<loop>.<loop>` with `variants=<id>.<id>` (six color copies per tinted loop, in the order pink, violet, blue, cyan, red, amber) and `light=RRGGBB`, the room lights' color (`000000` when off). `light=` can come on its own while the app is open; Home Assistant sends it when the office lights change. `tint=own|follow|pink|violet|blue|cyan|red|amber` sets the Color option, as the remote would (Home Assistant's dashboard dropdown sends it). The ECP query must stay under about 4 KB.

ECP answers 404 to a raw `:`, `/` or `,` in the query (lists use `.`), and Home Assistant's HTTP client decodes `%3A`/`%2F`, so pass Immich asset ids and the album share key, never URLs.

### Remote

| Button | Does |
|---|---|
| Right or >> | next loop in the saved playlist, which then repeats (starts the loops from any scene) |
| Left or << | previous loop |
| OK or Play/Pause | pause or resume the loop (or the color drift) |
| Down | options panel: Up/Down choose a row, Left/Right change it, Back closes. Loop (by name), Color (Loop's own, Follow lights, or pink, violet, blue, cyan, red, amber: plays that color copy of the loop when it has one), Start with (random or last loop), Brightness, Size, Auto-rotate, Rotate every, Sound (unmutes loops that have an audio track); saved on the Roku. Roku TVs keep ★ for their own Settings panel while video plays |
| Back | leave the app |

A loop you pick (remote, options panel, Home Assistant) cuts to black and shows as soon as it plays. Automatic changes (auto-rotate, a loop ending, Follow lights) fade through black, 1 s out and 1 s in, and the new loop fades in only once it plays. A loop that fails to load is retried after 5 seconds instead of skipped.

### Making loops

Loops live in a folder Immich imports as an external library, in an album with a shared link; the app plays them with the link's key. The look is real footage floating on pure black:

- Crush the blacks so only the subject lights up the wall: `ffmpeg -vf "curves=all='0/0 0.08/0 1/1'"`.
- H.264 at 3-4 Mbps, no audio, 10 minutes each.
- YouTube sources often burn in a channel logo or a Subscribe bar that pops up every minute or two. Scan the loop before it goes on the wall: `ffmpeg -i loop.mp4 -vf "crop=<area>,signalstats,metadata=print:key=lavfi.signalstats.YMAX:file=ymax.txt" -f null -` lists every frame where that area lights up. Paint it black only over those frames (`drawbox=...:color=black:t=fill:enable='between(t,a,b)+...'`); a box left on longer clips anything that swims through.
- Color copies for the Color option: `tools/tint.sh loop.mp4` writes `loop~pink.mp4` and the other five next to it. Add them to the album and list their ids for `variants=`. The Roku can't tint video live, so these are separate files.
- For a short shot, make a crossfade loop: trim the shot, `xfade` its last seconds into its start, then `-stream_loop -1 -t 600 -c copy` to 10 minutes.

No footage is included in this repo.

## Development

Edit `roku/`, run `./deploy.sh`, and watch the app's log on the Roku's debug console: `nc <roku> 8085`. `DECISIONS.md` holds the design decisions. Tests: `python3 -m unittest discover tests` (the loops file parser); `tests/color-follow.sh` runs on a projector.

## License

[MIT](LICENSE) for the code.
