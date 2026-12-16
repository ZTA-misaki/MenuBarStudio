# Icon generation

`generate_icon.py` draws the MenuBar Studio app icon purely in code (SDF shapes + gradients) — no bitmap assets, no external fonts. `icon-proof.png` is a review sheet showing the icon on light/dark backgrounds, at small sizes, and on a mock menu bar. Text on the proof sheet is explanatory only and is never included in the icon.

## Outputs

Everything is written to `Resources/Icon/`:

| File | Spec | Notes |
| --- | --- | --- |
| `AppIcon-1024.png` | 1024×1024 RGBA | Master; transparent background, 824 px artwork inside a 100 px safe margin |
| `AppIcon-512.png` | 512×512 RGBA | Preview / About page; also used as `icon_512x512.png` |
| `AppIcon.iconset/` | 10 PNGs | 16 / 32 / 64 / 128 / 256 / 512 / 1024, 1× and 2× |
| `AppIcon.icns` | ~2.0 MB | Built with `iconutil -c icns` from the iconset |
| `tools/icon-proof.png` | 1680×1368 | Review sheet: light/dark wallpaper, size ladder, nearest-neighbour zooms, mock menu bar |

Optical-size mapping:

| iconset file | Pixel size | Layout |
| --- | --- | --- |
| `icon_16x16.png` | 16 | mini (three status dots, no ≡, thickest arrow) |
| `icon_16x16@2x.png` / `icon_32x32.png` | 32 | compact (larger status glyphs and arrow) |
| `icon_32x32@2x.png` | 64 | standard |
| `icon_128x128.png` … `icon_512x512@2x.png` | 128 / 256 / 512 / 1024 | standard |

## Regenerate

Requirements: Python 3.9+, `numpy` ≥ 1.24, `Pillow` ≥ 10, and macOS `iconutil` (Command Line Tools). The build is deterministic (fixed seed) and takes ~15 s on Apple silicon.

```bash
# from the repository root
python3 tools/generate_icon.py                 # write icon artifacts only
python3 tools/generate_icon.py --proof         # also write tools/icon-proof.png
python3 tools/generate_icon.py --only-master   # redraw AppIcon-1024.png / AppIcon-512.png only (~5 s)
python3 tools/generate_icon.py --out /tmp/icon # write somewhere else while experimenting
python3 tools/generate_icon.py --skip-icns     # skip iconutil (non-macOS environments)
```

The outputs are consumed by `Scripts/build.sh`: it copies `Resources/Icon/AppIcon.icns` into the bundle (`CFBundleIconFile = AppIcon`) and bundles `AppIcon-512.png`. **Re-run `Scripts/build.sh` after regenerating icons** so `dist/MenuBar Studio.app` gets the new `.icns`.

## Verify

```bash
cd Resources/Icon

# Master / preview
sips -g pixelWidth -g pixelHeight -g hasAlpha AppIcon-1024.png
sips -g pixelWidth -g pixelHeight -g hasAlpha AppIcon-512.png

# All 10 iconset images
for f in AppIcon.iconset/*.png; do
  printf "%-24s " "$(basename "$f")"
  sips -g pixelWidth -g pixelHeight -g hasAlpha "$f" | awk '/pixelWidth/{w=$2}/pixelHeight/{h=$2}/hasAlpha/{a=$2}END{printf "%sx%s alpha=%s\n",w,h,a}'
done

# Check the .icns can be unpacked back into all sizes
iconutil -c iconset AppIcon.icns -o /tmp/verify.iconset && ls /tmp/verify.iconset
```

Expected: all 10 iconset images are RGBA at the sizes above; the master has transparent corners/edges and alpha 255 at the centre; `iconutil -c iconset AppIcon.icns` extracts all 10 representations.

## Design notes

The artwork is a 1024-unit design:

- **Body**: an 824 px superellipse (exponent 4.9, close to macOS's continuous-corner squircle) with a 100 px margin. Deep indigo gradient (`#1E1779 → #4727D0 → #915AFB`) with purple/blue/magenta glows, a diagonal glass highlight, subtle grain, an inner rim light and a soft drop shadow.
- **Menu bar strip**: a dark translucent band across the top (y 100–340) with a hairline highlight. On the left is a ≡ menu mark; on the right four white status glyphs (ring, dot, rounded square, capsule).
- **Spacing control**: two 60×310 rounded "tracks" flank a bright cyan double-headed arrow (`#C6FDFF → #12BDED`), with highlights and glow so the ↔ stays legible down to 32 px. The composition is mirror-symmetric about x=512.
- **Ticks**: eleven ticks below the tracks (centre one glowing) on the standard layout (≥64 px); small sizes omit them.
- **Transparency**: no text; everything except shadow/glow stays inside the squircle. Corners and canvas edges are fully transparent.

Key colours:

| Role | Colours |
| --- | --- |
| Body gradient | `#1E1779` → `#2B1CA6` → `#4727D0` → `#6C38EC` → `#915AFB` |
| Glows | lilac `#B18CFF`, blue `#3B6BFF`, magenta `#D66BFF` |
| Menu bar strip | `#07051F` → `#241A66`, 94%→80% opacity, hairline `#F2EEFF` |
| Glyphs / tracks | white → `#B3A1FF` |
| Accent (arrow / centre tick) | `#C6FDFF` → `#4FEDFF` → `#12BDED`, glow `#2CC9FF` |

Optical variants: `standard` (≥64 px, all detail), `compact` (32 px: wider tracks, thicker arrow, larger glyphs, no ticks/grain), `mini` (16 px: even larger arrow, three-dot glyphs, no ≡ mark). Parameters live in the `STANDARD / COMPACT / MINI` dictionaries at the top of the script.

Implementation: analytic SDF shapes drawn at 2× supersampling, premultiplied-alpha float compositing, then Pillow Lanczos downsampling from a 2048 px master (small sizes render their optical variant directly); outputs ≥128 px get ±0.5/255 RGB dither to avoid banding. Glows/shadows use zero-padded FFT Gaussian blur; fixed seed `20261217`; no network access and no bitmap inputs. Proof-sheet captions use SF Pro (falling back to Helvetica / Pillow default); they never enter the icon.
