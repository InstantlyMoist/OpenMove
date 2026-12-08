# Offline maps

The Maps app (`app:Maps`) shows OpenStreetMap data on the tablet with no network. Each region is a
*pack*: a folder `<home>/maps/<pack-id>/` with a tiled binary file `map.omp` and a small `pack.json`. A whole
country fits (the Netherlands is a few hundred MB). A pack is downloaded only when the user taps Download, from
the release index; packs copied onto the tablet by hand show up too. Nothing is bundled in the launcher.

Map data: © OpenStreetMap contributors, licensed under the ODbL
(https://www.openstreetmap.org/copyright). The app shows this credit on the map and on the download screen.

## Files

| File | What it does |
|---|---|
| `rmshell/qml/Maps.qml` | the app: home (packs found on the tablet, saved places), download, map, search |
| `rmshell/qml/MapsLib.js` | pure helpers: projection, zoom, scale bar, distances, index checks, update check, bookmarks (tests in `tests/maps.test.js`) |
| `rmshell/qml/rules/Maps.qml` | the ? sheet |
| `rmshell/mappack.h` | the pack format (structs, varints, search-key folding), shared by converter and app |
| `rmshell/mapview.h`, `rmshell/mapview.cpp` | `MapView`: memory-maps a pack, decodes only the tiles in view (LRU cache), draws them with QPainter, answers searches, lists installed packs |
| `rmshell/tools/maprender.cpp`, `scripts/render-map-test.sh` | offline renderer test: draws views of a pack to PNG with `MapView`'s own code (Qt offscreen) and prints paint times |
| `scripts/build-map-pack.sh` | builds a pack from a Geofabrik extract inside the Lima VM `rmbuild` |
| `scripts/map_pack.cpp` | the converter (libosmium): PBF to `map.omp` + `pack.json` |

## Installed packs

`MapView.installedPacks()` lists `<home>/maps/*/` folders that hold a valid `map.omp`; the name, date and box come
from `pack.json`, so the list works offline and without the release index. A folder with only `map.omp` still
shows (named by its folder, box from the file header). After a download the app writes `pack.json` itself.

```json
{"id":"nl","name":"Netherlands","format":1,"file":"map.omp","bbox":[3.0,50.7,7.3,53.7],"size":512345678,"date":"2026-12-08"}
```

## Pack format (`map.omp`, format 1)

All numbers are little endian. The file is read through a memory map: nothing is loaded up front.

```
Header (256 bytes)   "OMP1", version 1, bbox (4 x int32, 1e-7 deg), 4 level records
                     {tileW, tileH in 1e-7 deg, ext 16384, indexOff, indexCount}, searchOff/searchCount, blobOff/blobLen
Tile data            zlib blobs, one per (level, tile), written level by level
Tile index per level IndexEntry (24 bytes) {tx, ty, off, len, rawLen}, sorted by (ty, tx): binary search, no table in RAM
Search records       SearchRec (20 bytes) {keyOff, nameOff, lon, lat (1e-7 deg), kind}, sorted by key string
Search names         NUL-terminated strings: folded key (lower case, no accents), then the display name if different
```

Tile grid: origin lon -180, lat 90, rows count south, so a tile is `(tx, ty)`. Levels:

| Level | Zoom | Tile size | Simplified to | Content |
|---|---|---|---|---|
| 0 overview | up to 9 | 1.0 x 0.5 deg | 120 m | motorway/trunk/primary, main rail, coast, big water and woods, city and town names |
| 1 mid | 10-12 | 0.25 x 0.125 deg | 15 m | roads up to tertiary, all rail, water over 0.05 km2, green over 0.3 km2, village and suburb names |
| 2 detail | 13+ | 0.0625 x 0.03125 deg | 0.8 m | every road and path, all water and green, street names, POIs, hamlets |
| 3 buildings | 15+ | same grid as level 2 | 0.7 m | buildings (loaded only when zoomed in) |

Inside a tile (after zlib) coordinates are integers 0..16384 across the tile, stored as zigzag varint deltas
(features are clipped to their tile with a small overlap, so seams do not show). Features come sorted by draw
order: area groups (water, green, building), line groups (road class 0-5, main rail, other rail, coast), label
groups (city, town, village, suburb, street, POI, hamlet; most important first). Each group is a varint count
followed by its records; see `rmshell/mappack.h`.

Search: names are folded (lower case, accents removed) and sorted; a record exists for the whole name and for every
later word of it, so a query matches the start of the name or of any word. The app binary-searches the mapped
records, so a search touches a few pages and loads nothing. Results: exact match first, then bigger places, then
the nearest to the map centre.

## MapView

* `packDir`, `centerLon`, `centerLat`, `zoom`, `loaded`, `box`, `mapsFolder`, `packBytes()`: as before.
* `search(query, limit, nearLon, nearLat)`, `nearestName(lon, lat)`, `installedPacks()`, `writePackInfo(id, name, date)`.
* A view needs the level for its zoom (and the buildings from zoom 15): the tiles in view plus a margin are
  decoded into compact int16 arrays and kept in an LRU cache of about 6 million points (24 MB).
* Drawing is batched: one path per road class across all tiles, minor roads and paths as a single thin line, flat
  caps, points under 0.6 px apart dropped. Labels: bigger places first, a label is skipped when it overlaps one
  already placed, at most 300. No animation; QML repaints once on pan release or zoom.

## Release index (`packs.json`)

The app reads `https://github.com/InstantlyMoist/OpenMove/releases/download/maps-1/packs.json` (cached on the
tablet for offline use). Shape:

```json
{ "version": 1,
  "packs": [
    { "id": "nl", "name": "Netherlands", "region": "Europe", "version": "2026-12-08",
      "bytes": 512345678, "sha256": "<sha256 of map.omp>",
      "url": "https://github.com/InstantlyMoist/OpenMove/releases/download/maps-1/nl-map.omp" } ] }
```

`id` must be lower-case letters, digits and dashes. Only `https` URLs are accepted. Entries that fail
these checks are skipped (`MapsLib.validPacks`). The download is saved as `<home>/maps/<id>/map.omp`; a newer
`version` than the installed `pack.json` date shows "Update".

## Building packs

```sh
sh scripts/build-map-pack.sh europe/luxembourg lu "$HOME/maps" Luxembourg
sh scripts/build-map-pack.sh europe/netherlands nl "$HOME/maps" Netherlands
```

The script runs in the VM: it downloads `download.geofabrik.de/<region>-latest.osm.pbf`, keeps the map's tags
(`osmium tags-filter`, relations included), compiles `scripts/map_pack.cpp` (needs `osmium-tool libosmium2-dev
libprotozero-dev libexpat1-dev libbz2-dev zlib1g-dev g++`, installed on demand) and runs it. The converter streams
the PBF twice (relations, then everything else; libosmium assembles multipolygons), simplifies each feature per level
with Douglas-Peucker, clips it to tiles and keeps the quantized tiles in memory until the end, then compresses and
writes them. It prints the byte count and sha256 of `map.omp` for the index.

Measured in the VM (14 cores, 28 GB):

| Pack | PBF | map.omp | Time | Peak RAM |
|---|---|---|---|---|
| Luxembourg | 46 MB | 13 MB (text format was 77 MB) | 1.5 s | 0.17 GB |
| Netherlands | 1.4 GB | 283 MB (6,500 tiles, 464k search records) | 48 s converter, 69 s whole script (filter, compile, copy) | 2.5 GB |

Paint times of `MapView` for one 858 x 1060 view of Amsterdam on an Apple-silicon core in the VM: zoom 9 about 280 ms,
zoom 12 about 220 ms, zoom 13 about 260 ms, zoom 14 about 150 ms, zoom 16 about 110 ms (decoding a cold tile adds
under 30 ms per view). Expect several times that on the tablet's CPU; nothing repaints except on pan release and zoom.

Memory grows with the output (tiles are held until the end), so a continent would need a split by country.

## CI job (to publish packs)

Not added to `.github/` (that folder belongs to the release work). Suggested job, to add separately:

```yaml
name: maps
on:
  workflow_dispatch:
    inputs:
      region: { description: "Geofabrik path, e.g. europe/netherlands", required: true }
      id: { description: "pack id, e.g. nl", required: true }
      name: { description: "display name, e.g. Netherlands", required: true }
jobs:
  pack:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - run: BUILD_VM=none sh scripts/build-map-pack.sh "${{ inputs.region }}" "${{ inputs.id }}" "$RUNNER_TEMP/maps" "${{ inputs.name }}"
      - run: cp "$RUNNER_TEMP/maps/${{ inputs.id }}/map.omp" "$RUNNER_TEMP/${{ inputs.id }}-map.omp"
      - uses: softprops/action-gh-release@v2
        with:
          tag_name: maps-1
          files: ${{ runner.temp }}/${{ inputs.id }}-map.omp
```

The script installs its build packages with `sudo apt-get` on first use (fine on a GitHub runner). Then add the
pack's entry (bytes and sha256 are printed by the script) to `packs.json` on the release.

## Testing

* `node --test tests/maps.test.js`: projection, scale, distances, search ranking, index checks, update check,
  bookmarks, and that the format constants in `mappack.h` match this document.
* Render check, no tablet needed: `sh scripts/render-map-test.sh <pack-dir> <out-prefix> <lon> <lat> <zoom>...`
  builds `MapView` in the VM, renders each zoom to `<out-prefix>-z<zoom>.png`, prints paint times, and tries a
  search and `nearestName`. Paths are as the VM sees them (`/var/tmp/...` works). `MAPVIEW_PROFILE=1` prints the
  time per drawing step.
* On a tablet: open `app:Maps#map` with a pack in `/home/root/omdemo/maps/<id>/` (or `RMSHELL_HOME` pointing at a test home).
