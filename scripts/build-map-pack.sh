#!/bin/sh
# Build one offline map pack for the Maps app from a Geofabrik OpenStreetMap extract.
#   sh scripts/build-map-pack.sh <region-path> <pack-id> <out-dir> [display-name]
#   e.g. sh scripts/build-map-pack.sh europe/luxembourg lu "$HOME/maps" Luxembourg
# The work runs in the Lima VM "rmbuild" (BUILD_VM=none: run right here; needs osmium-tool, libosmium2-dev,
# zlib1g-dev, g++). The VM cannot see every host folder, so the pack is built under /var/tmp/omap-<id>
# and copied out to <out-dir>/<pack-id>/{map.omp,pack.json}.
# Steps: osmium tags-filter (keep what the map draws) -> scripts/map_pack.cpp (tiles, levels, search index).
# Prints the byte count and sha256 of map.omp for the release index (packs.json).
# Data: OpenStreetMap, (c) OpenStreetMap contributors, ODbL (https://www.openstreetmap.org/copyright).
set -eu
REGION=${1:?region path, e.g. europe/netherlands}
ID=${2:?pack id, e.g. nl}
OUT=${3:?output folder on this machine}
NAME=${4:-$(basename "$REGION" | awk '{print toupper(substr($0,1,1)) substr($0,2)}')}
R=$(cd "$(dirname "$0")/.." && pwd)
VM=${BUILD_VM:-rmbuild}
RUN="limactl shell $VM bash -c"; [ "$VM" = none ] && RUN="bash -c"
$RUN 'set -eu
W=/var/tmp/omap-'"$ID"'; mkdir -p "$W"; cd "$W"
command -v osmium >/dev/null && [ -d /usr/include/osmium ] || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y osmium-tool libosmium2-dev libprotozero-dev libexpat1-dev libbz2-dev zlib1g-dev g++ >/dev/null
PBF=$W/'"$ID"'.osm.pbf
[ -s "$PBF" ] || { curl -fL --retry 3 -o "$PBF.part" "https://download.geofabrik.de/'"$REGION"'-latest.osm.pbf" && mv "$PBF.part" "$PBF"; }
# keep only what the map draws: roads, rail, coast, water, green, buildings, places and named POIs
osmium tags-filter -o "$W/keep.osm.pbf" --overwrite "$PBF" \
  w/highway w/railway=rail w/natural=water,wood,scrub,coastline w/waterway=riverbank \
  w/landuse=reservoir,basin,forest,meadow,grass,recreation_ground,village_green,orchard,vineyard,allotments \
  w/leisure w/building w/water n/place n/amenity n/tourism n/railway=station \
  r/natural=water,wood,scrub r/water r/waterway=riverbank r/leisure r/building \
  r/landuse=reservoir,basin,forest,meadow,grass,recreation_ground,village_green,orchard,vineyard,allotments
g++ -O2 -std=c++17 -o "$W/map_pack" "'"$R"'/scripts/map_pack.cpp" -lz -lexpat -lbz2 -lpthread
mkdir -p "$W/out/'"$ID"'"
/usr/bin/time -v "$W/map_pack" "$W/keep.osm.pbf" "$W/out/'"$ID"'" "'"$ID"'" "'"$NAME"'" 2> "$W/build.log" || { tail -20 "$W/build.log"; exit 1; }
grep -E "wrote|done|level|features|Maximum resident|Elapsed" "$W/build.log"
echo "BYTES $(wc -c < "$W/out/'"$ID"'/map.omp") SHA256 $(sha256sum "$W/out/'"$ID"'/map.omp" | cut -d" " -f1)"
'
mkdir -p "$OUT/$ID"
$RUN "cat /var/tmp/omap-$ID/out/$ID/pack.json" > "$OUT/$ID/pack.json"
$RUN "cat /var/tmp/omap-$ID/out/$ID/map.omp" > "$OUT/$ID/map.omp"
echo "pack $ID: $(wc -c < "$OUT/$ID/map.omp") bytes at $OUT/$ID/map.omp"
