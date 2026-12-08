#!/bin/sh
# Build one offline map pack for the Maps app from a Geofabrik OpenStreetMap extract.
#   sh scripts/build-map-pack.sh <region-path> <pack-id> <out-dir>
#   e.g. sh scripts/build-map-pack.sh europe/luxembourg lu "$HOME/maps"
# The work runs in the Lima VM "rmbuild" (BUILD_VM=none: run right here, with osmium-tool installed).
# The VM cannot see every host folder, so the pack is built under /var/tmp and copied out to <out-dir>/<pack-id>/map.txt.
# Prints the byte count and sha256 for the release index (packs.json).
# Data: OpenStreetMap, © OpenStreetMap contributors, ODbL (https://www.openstreetmap.org/copyright).
set -eu
REGION=${1:?region path, e.g. europe/netherlands}
ID=${2:?pack id, e.g. nl}
OUT=${3:?output folder on this machine}
R=$(cd "$(dirname "$0")/.." && pwd)
VM=${BUILD_VM:-rmbuild}
RUN="limactl shell $VM bash -c"; [ "$VM" = none ] && RUN="bash -c"
$RUN 'set -eu
W=/var/tmp/omap-'"$ID"'; mkdir -p "$W"; cd "$W"
command -v osmium >/dev/null || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y osmium-tool >/dev/null
PBF=$W/'"$ID"'.osm.pbf
[ -s "$PBF" ] || curl -fL --retry 3 -o "$PBF" "https://download.geofabrik.de/'"$REGION"'-latest.osm.pbf"
# keep only what the map draws: roads, rail, water, green, buildings, places and named POIs
osmium tags-filter -o "$W/keep.osm.pbf" --overwrite "$PBF" \
  w/highway w/railway=rail w/natural=water,wood,scrub \
  w/landuse=reservoir,basin,forest,meadow,grass,recreation_ground,village_green,orchard,vineyard,allotments \
  w/leisure w/building w/water n/place n/amenity n/tourism n/railway=station
osmium export -f geojsonseq -o "$W/features.geojsonseq" --overwrite "$W/keep.osm.pbf"
mkdir -p "$W/out/'"$ID"'"
python3 "'"$R"'/scripts/map_pack.py" "$W/features.geojsonseq" "$W/out/'"$ID"'/map.txt"
echo "BYTES $(wc -c < "$W/out/'"$ID"'/map.txt") SHA256 $(sha256sum "$W/out/'"$ID"'/map.txt" | cut -d" " -f1)"
'
mkdir -p "$OUT/$ID"
$RUN "cat /var/tmp/omap-$ID/out/$ID/map.txt" > "$OUT/$ID/map.txt"
echo "pack $ID: $(wc -c < "$OUT/$ID/map.txt") bytes at $OUT/$ID/map.txt"
