# Offline maps

The Maps app (`app:Maps`) shows OpenStreetMap data on the tablet with no network. Each region is a
*pack*: a folder `<home>/maps/<pack-id>/` with a map file and a small `pack.json`. The map file is normally a
**Mapsforge map** (`region.map`) downloaded from https://download.mapsforge.org/maps/v5/ when the user taps
Download (nobody builds or hosts packs for the app). A pack in our own format (`map.omp`, see below) copied onto
the tablet by hand works too; the folder holds one or the other and `MapView` picks the reader by the file it finds.
A whole country fits (the Netherlands is 946 MB as a Mapsforge file). Nothing is bundled in the launcher.

Map data: © OpenStreetMap contributors, licensed under the ODbL
(https://www.openstreetmap.org/copyright). The maps are built and served by mapsforge.org. The app shows both
credits on the map and on the download screen.

## Files

| File | What it does |
|---|---|
| `rmshell/qml/Maps.qml` | the app: home (packs found on the tablet, saved places), download, map, search |
| `rmshell/qml/MapsLib.js` | pure helpers: projection, zoom, scale bar, distances, parsing of the download.mapsforge.org listing, update check, bookmarks (tests in `tests/maps.test.js`, listing fixtures in `tests/fixtures/mapsforge-*.html`) |
| `rmshell/qml/rules/Maps.qml` | the ? sheet |
| `rmshell/mappack.h` | the pack format (structs, varints, search-key folding), shared by converter and app |
| `rmshell/mapsforge.h`, `rmshell/mapsforge.cpp` | the Mapsforge reader (Qt free): header, sub-files, tile decoding into the shapes `MapView` draws, the search index builder |
| `rmshell/mapview.h`, `rmshell/mapview.cpp` | `MapView`: memory-maps a pack (either format), decodes only the tiles in view (LRU cache), draws them with QPainter, answers searches, runs the index build thread, lists installed packs |
| `rmshell/tools/maprender.cpp`, `scripts/render-map-test.sh` | offline renderer test: draws views of a pack to PNG with `MapView`'s own code (Qt offscreen) and prints paint times |
| `scripts/build-map-pack.sh` | (optional, not used by the app any more) builds a `map.omp` pack from a Geofabrik extract inside the Lima VM `rmbuild` |
| `scripts/map_pack.cpp` | the converter for that (libosmium): PBF to `map.omp` + `pack.json` |

`rmshell/build.sh` (and so the CI build) compiles every `rmshell/*.cpp`, so `mapsforge.cpp` needs no build change.

## Downloads (download.mapsforge.org)

The app browses `https://download.mapsforge.org/maps/v5/`: the root lists the continents (`africa/ asia/
australia-oceania/ central-america/ europe/ north-america/ russia/ south-america/ world/`), a continent lists
countries and sometimes sub-folders (`europe/germany/`, `north-america/us/`), a folder holds `.map` files. The
listing is Apache's HTML directory index; `MapsLib.parseListing` reads each row (href, last-modified, size such as `44M`) and is
tested against captured listings. Folders and maps are shown by name (a country that has both a `france.map` and a
`france/` folder shows both); the last listing of each folder is cached (`<home>/data/mapsdir-*.json`) so the list
still shows offline.

* A map is saved as `<home>/maps/<id>/region.map` with `id` = the server path without `.map`, dashes for slashes
  (`europe-netherlands`). Download uses `FileDownload` (resumable: the `.part` file stays after Pause or a lost
  connection and the next Download asks for the rest with an HTTP `Range`; the server supports it).
* The files have no published checksum. After the download the app checks the Mapsforge header
  (`MapView.verifyMapsforge`: magic `mapsforge binary OSM`, version 3 to 5, and the file size in the header equals the
  real size); a failing file is deleted.
* `pack.json`: `{"id","name","source" (the url),"date" (the listing's Last-Modified, "YYYY-MM-DD HH:MM"),"size","format":"mapsforge","file":"region.map","bbox"}`.
  "Update" shows when the listing's date is newer than `pack.json`'s; the old file stays in place until the new one is complete.
* The data is from mapsforge.org (built weekly to monthly from OpenStreetMap); no sign-up needed.

## Installed packs

`MapView.installedPacks()` lists `<home>/maps/*/` folders that hold a valid `map.omp` or a Mapsforge `region.map` (any
single `*.map` works for a hand-copied file); the name and date come from `pack.json`, so the list works offline. A folder
without `pack.json` still shows (named by its folder, box from the file header). After a download the app writes
`pack.json` itself. Example for a `map.omp` pack:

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

## Mapsforge reader (`mapsforge.cpp`)

Spec: https://github.com/mapsforge/mapsforge/blob/master/docs/Specification-Binary-Map-File.md. Versions 3 to 5 are read
(version 5 adds variable tag values such as `building:levels=%b`; they are parsed and skipped). All numbers are big
endian. The file is memory-mapped like a `map.omp`; nothing is loaded up front.

* **Header**: magic, header size, version, file size, creation date, bounding box (micro degrees), tile size, projection,
  flags (debug info, start position, start zoom, languages, comment, created-by), the POI tag table and the way tag table
  (`"key=value"` strings; the tag id is the index; a value of `%b %i %f %h %s` means the value is stored with each object),
  and the zoom intervals. Mapsforge files have 3 sub-files, e.g. `{base 5: zoom 0-7, base 10: 8-11, base 14: 12-21}`.
* **Sub-file**: a tile index (5 bytes per tile, row by row for the tiles covering the bbox at the base zoom: the top bit means
  "all water", the other 39 bits are the offset), then the tile data. A tile starts with a zoom table (POI and way counts for
  every zoom level of the interval, so a view at zoom z decodes only the first rows up to z), the offset of the first way, the POIs, then the ways.
* **POI**: position (offset from the tile's top-left corner), layer/tag count byte, tag ids, flags, name, house number, elevation.
* **Way**: size (so unwanted ways are skipped without parsing), a 16 bit sub-tile mask, tag ids, flags (name, house number, ref,
  label position, several data blocks, double delta), then the coordinate blocks: the first is the outline, the others are holes.
  Coordinates are single delta (offset from the previous node) or double delta (change of the offset); the first node is
  relative to the tile corner. Names may be a list `default\rlang\blocalized\r...`: the default (first) name is used.
* **Tile to drawing**: a tile is decoded into the same shapes as a map.omp tile (int16 points, rings, lines, labels), in tile
  units 0..8192 (web mercator, so x and y are square; geographic positions go through a 32-step interpolation table per tile).
  Lines are cut to the tile plus a margin (ways are stored whole in every tile they touch). The cache key holds the zoom
  because what is decoded depends on it.
* **Mapping to the draw groups**: `highway=` motorway* to class 0, trunk/primary 1, secondary 2, tertiary 3, residential/unclassified/living_street/road 4,
  service/footway/path/cycleway/pedestrian/track/steps 5 (class 4 is decoded from zoom 13, class 5 from zoom 15);
  `railway=rail` main rail, `light_rail`/`narrow_gauge` other rail, rail with a `service=` tag skipped; `natural=coastline` coast;
  areas `natural=water`, `waterway=riverbank`, `landuse=reservoir/basin` as water; `natural=wood/scrub`, `leisure=park/garden/playground/pitch/golf_course`,
  `landuse=forest/meadow/grass/recreation_ground/village_green/orchard/vineyard/allotments` as green; `building=*` as building (decoded from zoom 15).
  POIs with `place=city/town/village/suburb/quarter/neighbourhood/hamlet` are the place labels; named POIs of the kinds
  the pack converter also keeps (cafe, restaurant, pharmacy, hospital, school, ..., hotel, museum, ..., railway stations) are POI labels
  (zoom 16); named roads of class 0 to 4 longer than 60 m are street labels (zoom 13).
* **Sea**: the sea is not implied by the coastline. The files carry polygons tagged `natural=sea` that cover the water of a
  region with `natural=nosea` polygons (the land) cut out of them. `MapView` paints sea (blue) first, then land (the paper
  colour), then green, water, roads and buildings, without anti-aliasing for these two so tile seams do not show. A tile whose
  index flag says "all water" gets a blue rectangle. This is what makes the North Sea and the IJsselmeer blue and
  inland countries (Luxembourg) white. Areas the file does not cover show as sea when the file has a sea polygon there (the edge of a clipped coastal file such as Monaco).

## Search index of a Mapsforge pack (`search.idx`)

Mapsforge files have no search index, so `MapView` builds one the first time a pack is opened (the download finishes by
opening it quietly), on a background thread with lowered priority. The map is usable meanwhile; the Search screen and the
map's bottom line show "Preparing search … N%" and `searchState` is `building`, then `ready`.

The build walks every tile of every sub-file in file order (all zoom rows, nothing drawn), and keeps named places
(`place=*`), named roads (all classes), named POIs (any amenity, shop, tourism, historic, leisure, railway station/halt,
peak) and named parks, lakes and the like. Names are de-duplicated per map cell (as the converter does: 0.02 degrees for places and streets, 0.002 for
POIs), at most 2.5 million names are kept (places always, streets and POIs only until then), and the finished
records are sorted and written to `<pack>/search.idx.tmp`, renamed to `search.idx` when whole. After each row of tiles the
file's pages are dropped (`madvise(MADV_DONTNEED)`) so reading a gigabyte map does not fill RAM. Memory is the name pool
plus records: about 40 MB for the Netherlands.

File layout (little endian): a 56 byte header `"OMS1", version 1, mapSize, mapDate, recOff, recCount, blobOff, blobLen`, then the
same 20 byte `SearchRec` records and NUL separated folded-key/name strings as the search part of `map.omp`, so the same binary search
serves both (`MapView::searchView`). `mapSize` and `mapDate` are those of the map: when the map is replaced by an update the
index no longer matches and is built again. Measured in the VM: Netherlands 787,135 records, 30 MB, about 1 s (the VM has fast storage; the tablet will take
longer); Luxembourg 1.8 MB.

## Building packs (optional: our own `map.omp` format)

The app does not need this any more (it downloads Mapsforge maps). The converter stays for hand-made packs:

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

## CI job (to publish packs, not used)

Not added to `.github/`; kept as a recipe in case packs in our own format are ever published again:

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

The script installs its build packages with `sudo apt-get` on first use (fine on a GitHub runner). The app has no index of such packs: copy the file to `<home>/maps/<id>/map.omp`.

## Testing

* `node --test tests/maps.test.js`: projection, scale, distances, search ranking, index checks, update check,
  bookmarks, and that the format constants in `mappack.h` match this document.
* Render check, no tablet needed: `sh scripts/render-map-test.sh <pack-dir> <out-prefix> <lon> <lat> <zoom>...`
  builds `MapView` in the VM, renders each zoom to `<out-prefix>-z<zoom>.png`, prints paint times, and tries a
  search and `nearestName`. Paths are as the VM sees them (`/var/tmp/...` works). `MAPVIEW_PROFILE=1` prints the
  time per drawing step.
* On a tablet: open `app:Maps#map` with a pack in `/home/root/omdemo/maps/<id>/` (or `RMSHELL_HOME` pointing at a test home).
