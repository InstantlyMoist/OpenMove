#!/usr/bin/env python3
"""Convert OpenStreetMap features (osmium export -f geojsonseq) into an OpenMove map pack (map.txt).

Usage: map_pack.py <features.geojsonseq> <out/map.txt>

Output format (read by rmshell/mapview.cpp; see docs/maps.md):
  OMMAP 1 minlon minlat maxlon maxlat
  R <cls> lon lat ...   roads: 0 motorway, 1 trunk/primary, 2 secondary, 3 tertiary, 4 minor, 5 path
  K <cls> lon lat ...   railway: 0 main line
  A <kind> lon lat ...  areas: w water, g green (parks, woods, meadows), b building
  P <kind> lon lat name places: city, town, village, suburb, street, poi

Pure standard library. Map data © OpenStreetMap contributors, ODbL.
"""
import json
import sys

ROAD = {"motorway": 0, "motorway_link": 0, "trunk": 1, "trunk_link": 1, "primary": 1, "primary_link": 1,
        "secondary": 2, "secondary_link": 2, "tertiary": 3, "tertiary_link": 3,
        "residential": 4, "unclassified": 4, "living_street": 4, "service": 4,
        "footway": 5, "path": 5, "cycleway": 5, "pedestrian": 5, "track": 5, "steps": 5}
GREEN_LANDUSE = {"forest", "meadow", "grass", "recreation_ground", "village_green", "orchard", "vineyard", "allotments"}
GREEN_LEISURE = {"park", "garden", "nature_reserve", "playground", "pitch", "golf_course"}
POI_AMENITY = {"cafe", "restaurant", "pharmacy", "hospital", "school", "bus_station", "fuel", "library",
               "post_office", "police", "fire_station", "museum", "theatre", "cinema", "place_of_worship", "parking"}
POI_TOURISM = {"hotel", "museum", "attraction", "viewpoint", "castle", "information"}
PLACE = {"city", "town", "village", "suburb", "hamlet"}
MIN_STEP = 0.00005          # ~5 m: drop closer points to keep the file small


def clean(s):
    return " ".join(str(s).split())


def thin(coords):
    out = [coords[0]]
    for lon, lat in coords[1:-1]:
        if abs(lon - out[-1][0]) + abs(lat - out[-1][1]) >= MIN_STEP:
            out.append((lon, lat))
    if len(coords) > 1:
        out.append(coords[-1])
    return out


def fmt(pts):
    return " ".join("%.5f %.5f" % (lon, lat) for lon, lat in pts)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    roads, rails, areas, places = [], [], [], []
    box = [181.0, 91.0, -181.0, -91.0]

    def grow(pts):
        for lon, lat in pts:
            box[0] = min(box[0], lon); box[1] = min(box[1], lat)
            box[2] = max(box[2], lon); box[3] = max(box[3], lat)

    with open(src, encoding="utf-8", errors="replace") as f:
        for raw in f:
            raw = raw.strip().lstrip("\x1e")
            if not raw:
                continue
            try:
                feat = json.loads(raw)
            except ValueError:
                continue
            props = feat.get("properties") or {}
            geom = feat.get("geometry") or {}
            gt = geom.get("type")
            c = geom.get("coordinates")
            if not c:
                continue
            name = clean(props.get("name", "")) if props.get("name") else ""
            hw = props.get("highway")
            rail = props.get("railway")
            if gt == "Point":
                if name and (props.get("amenity") in POI_AMENITY or props.get("tourism") in POI_TOURISM
                             or rail == "station"):
                    grow([c]); places.append(("poi", c[0], c[1], name))
                elif name and props.get("place") in PLACE:
                    grow([c]); places.append((props["place"] if props["place"] != "hamlet" else "village", c[0], c[1], name))
                continue
            if gt == "LineString":
                pts = thin(c)
                if len(pts) < 2:
                    continue
                if hw in ROAD:
                    cls = ROAD[hw]
                    grow(pts); roads.append((cls, pts))
                    if name and cls <= 4 and len(pts) >= 2:
                        mid = pts[len(pts) // 2]
                        places.append(("street", mid[0], mid[1], name))
                elif rail == "rail":
                    grow(pts); rails.append(pts)
                continue
            if gt == "Polygon" or gt == "MultiPolygon":
                rings = [c[0]] if gt == "Polygon" else [p[0] for p in c]
                for ring in rings:
                    pts = thin(ring)
                    if len(pts) < 4:
                        continue
                    kind = None
                    if props.get("natural") == "water" or props.get("landuse") in ("reservoir", "basin") or props.get("water"):
                        kind = "w"
                    elif props.get("leisure") in GREEN_LEISURE or props.get("landuse") in GREEN_LANDUSE \
                            or props.get("natural") in ("wood", "scrub"):
                        kind = "g"
                    elif props.get("building"):
                        kind = "b"
                    if kind:
                        grow(pts); areas.append((kind, pts))
    with open(dst, "w", encoding="utf-8") as out:
        out.write("OMMAP 1 %.5f %.5f %.5f %.5f\n" % tuple(box))
        for cls, pts in roads:
            out.write("R %d %s\n" % (cls, fmt(pts)))
        for pts in rails:
            out.write("K 0 %s\n" % fmt(pts))
        order = {"w": 0, "g": 1, "b": 2}
        for kind, pts in sorted(areas, key=lambda a: order[a[0]]):
            out.write("A %s %s\n" % (kind, fmt(pts)))
        seen = set()
        for kind, lon, lat, name in places:
            key = (kind, name, round(lon, 4), round(lat, 4))
            if key in seen:
                continue
            seen.add(key)
            out.write("P %s %.5f %.5f %s\n" % (kind, lon, lat, clean(name)))
    print("roads %d, rails %d, areas %d, places %d -> %s" % (len(roads), len(rails), len(areas), len(seen), dst))


if __name__ == "__main__":
    main()
