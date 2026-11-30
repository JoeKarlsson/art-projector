# Art Projector

A sideloaded Roku app that turns the office TCL Roku projector into an ambient display and
photo-shoot backdrop. Home Assistant picks the scene over Roku ECP; the projector itself has
no internet access.

## Scenes

| scene | params | what it shows |
|-------|--------|---------------|
| `color` | `color=RRGGBB` | solid backdrop |
| `drift` | `palette=vaporwave\|chinatown\|sunset\|ocean\|ember` or `colors=RRGGBB.RRGGBB...`, `seconds=` per color | slow loop through colors |
| `video` | `asset=<Immich id>&key=<share key>` or `url=` (curl only) | full-screen muted loop |
| `image` | `asset=&key=` or `url=`, `x= y= w= h=` | a photo fitted into a frame box (default 1400x900, centered) |
| `shuffle` | (uses the saved `playlist=<id>.<id>` and `key=` any earlier command carried) | a random loop, repeated until you pick another (auto-rotate moves on when it ends); also the Roku screensaver |
| `nowplaying` | `art=`, `title=`, `artist=`, `color=` | album art with track info |

```bash
curl -X POST "http://<projector>:8060/launch/dev?scene=drift&palette=vaporwave"   # starts the app
curl -X POST "http://<projector>:8060/input?scene=color&color=000000"             # app already open
```

ECP answers 404 to a raw `:`, `/` or `,` in the query (lists use `.`), and Home Assistant's HTTP client decodes
`%3A`/`%2F`, so Home Assistant passes Immich asset ids and the album share key, never URLs.

## Remote

| Button | Does |
|---|---|
| Right or >> | next loop in the saved playlist, which then repeats (starts the loops from any scene) |
| Left or << | previous loop |
| OK or Play/Pause | pause or resume the loop (or the color drift) |
| Down | options: auto-rotate on or off (OK changes it). Roku TVs keep ★ for their own Settings panel while video plays |
| Back | leave the app |

A loop that fails to load is retried after 5 seconds instead of skipped.

## Deploy

Developer mode on (remote: Home x3, Up x2, Right, Left, Right, Left, Right), then:

```bash
ROKU_HOST=<projector> ROKU_DEV_PASSWORD=<pw> IMMICH_URL=http://<immich>:2283 ./deploy.sh
```

## Loops

Loops live in a folder Immich imports as an external library, in an album with a shared link
(the app plays them with the link's key). Real footage only, blacks crushed to pure black so only the animals light up the wall
(`ffmpeg -vf "curves=all='0/0 0.08/0 1/1'"`, H.264 3-4 Mbps, no audio, 10 min each; short shots are crossfade loops repeated to 10 min: trim the shot, `xfade` its last seconds into its start, then `-stream_loop`). Personal,
at-home use; not redistributed.

