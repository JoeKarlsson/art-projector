# Art Projector

A sideloaded Roku app that turns the office TCL Roku projector into an ambient display and
photo-shoot backdrop. Home Assistant picks the scene over Roku ECP; the projector itself has
no internet access.

## Scenes

| scene | params | what it shows |
|-------|--------|---------------|
| `color` | `color=RRGGBB` | solid backdrop |
| `drift` | `palette=vaporwave\|chinatown\|sunset\|ocean\|ember` or `colors=RRGGBB,RRGGBB,...`, `seconds=` per color | slow loop through colors |
| `video` | `name=<loop>` (from HA `www/art-projector/<loop>.mp4`) or `url=` (curl only) | full-screen muted loop |
| `nowplaying` | `art=`, `title=`, `artist=`, `color=` | album art with track info |

```bash
curl -X POST "http://<projector>:8060/launch/dev?scene=drift&palette=vaporwave"   # starts the app
curl -X POST "http://<projector>:8060/input?scene=color&color=000000"             # app already open
```

ECP answers 404 to a raw `:` or `/` in the query, and Home Assistant's HTTP client decodes
`%3A`/`%2F`, so Home Assistant passes loop names, never URLs.

## Deploy

Developer mode on (remote: Home x3, Up x2, Right, Left, Right, Left, Right), then:

```bash
ROKU_HOST=<projector> ROKU_DEV_PASSWORD=<pw> ./deploy.sh
```

## Loops

Real footage only, blacks crushed to pure black so only the animals light up the wall
(`ffmpeg -vf "curves=all='0/0 0.08/0 1/1'"`, H.264 3 Mbps, no audio, 10 min each). Personal,
at-home use; not redistributed.

