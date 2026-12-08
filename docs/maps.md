# Offline maps

The Maps app (`app:Maps`) shows OpenStreetMap data on the tablet with no network. Each region is a
*pack*: one `map.txt` file in `<home>/maps/<pack-id>/`. A pack is downloaded only when the user taps
Download, from the release index. Nothing is bundled in the launcher.

Map data: © OpenStreetMap contributors, licensed under the ODbL
(https://www.openstreetmap.org/copyright). The app shows this credit on the map and on the download screen.

## Files

| File | What it does |
|---|---|
| `rmshell/qml/Maps.qml` | the app: home (regions, saved places), download, map, search |
| `rmshell/qml/MapsLib.js` | pure helpers: projection, zoom, scale bar, distances, search ranking, index checks, bookmarks (tests in `tests/maps.test.js`) |
| `rmshell/qml/rules/Maps.qml` | the ? sheet |
| `rmshell/mapview.h`, `rmshell/mapview.cpp` | `MapView`: reads a pack and draws it with QPainter (roads by class, rail, water, parks, buildings from zoom 15, place names) |
| `scripts/build-map-pack.sh` | builds a pack from a Geofabrik extract inside the Lima VM `rmbuild` |
| `scripts/map_pack.py` | converter from OSM features (`osmium export -f geojsonseq`) to `map.txt` (standard library only) |

## Pack format (`map.txt`)

Plain text, one feature per line, coordinates as decimal `lon lat` pairs:

```
OMMAP 1 minlon minlat maxlon maxlat
R <cls> lon lat lon lat ...      road: 0 motorway, 1 trunk/primary, 2 secondary, 3 tertiary, 4 minor, 5 path
K <cls> lon lat ...              railway: 0 main line
A <kind> lon lat ...             area: w water, g green (park, wood, meadow), b building
P <kind> lon lat name            place: city, town, village, suburb, street, poi
```

The first line gives the pack's box; the app uses it to centre a new pack and to check that a saved place
belongs to it.

## Release index (`packs.json`)

The app reads `https://github.com/InstantlyMoist/OpenMove/releases/download/maps-1/packs.json` (cached on the
tablet for offline use). Shape:

```json
{ "version": 1,
  "packs": [
    { "id": "lu", "name": "Luxembourg", "region": "Europe", "version": "2026-12-01",
      "bytes": 76732300, "sha256": "13ab063071d085f44db2ca10fac0bd6dd64f8154233d34898a29b7d4e60a2922",
      "url": "https://github.com/InstantlyMoist/OpenMove/releases/download/maps-1/lu-map.txt" } ] }
```

`id` must be lower-case letters, digits and dashes. Only `https` URLs are accepted. Entries that fail
these checks are skipped (`MapsLib.validPacks`).

## Building packs

```sh
sh scripts/build-map-pack.sh europe/luxembourg lu "$HOME/maps"
```

The script downloads `download.geofabrik.de/<region>-latest.osm.pbf` in the VM, filters the tags the map
draws (`osmium tags-filter`), exports GeoJSON sequences, and runs `scripts/map_pack.py`. It prints the byte
count and sha256 for the index.

Measured: Luxembourg (46 MB PBF) gives a 77 MB `map.txt` with 140k road segments and 33k names, built in
about 35 s. The text format is roughly 1.7 times the PBF size, so a country-sized pack is large: the
Netherlands would be well over 1 GB as text. Before publishing country packs, compress the file (gzip with
zlib in `MapView`) or split it per province.

## CI job (to publish packs)

Not added to `.github/` (that folder belongs to the release work). Suggested job, to add separately:

```yaml
name: maps
on:
  workflow_dispatch:
    inputs:
      region: { description: "Geofabrik path, e.g. europe/luxembourg", required: true }
      id: { description: "pack id, e.g. lu", required: true }
jobs:
  pack:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - run: sudo apt-get install -y osmium-tool python3
      - run: sh scripts/build-map-pack.sh "${{ inputs.region }}" "${{ inputs.id }}" "$RUNNER_TEMP/maps"
      - uses: softprops/action-gh-release@v2
        with:
          tag_name: maps-1
          files: ${{ runner.temp }}/maps/${{ inputs.id }}/map.txt
```

Then add the pack's entry to `packs.json` on the release.

## Testing

- `node --test tests/maps.test.js` covers projection, scale, distances, search order, index checks and bookmarks.
- Render check: open `app:Maps#map` on a tablet with the pack in `/home/root/omdemo/maps/lu/map.txt`
  (or `RMSHELL_HOME` pointing at a test home).
