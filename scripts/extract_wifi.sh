#!/usr/bin/env bash
# Extract WiFi-tagged places, with the geometry they need, from an OSM file as GeoJSON-seq.
#
#   extract_wifi.sh <s3://…/planet.osm.pbf | local.osm.pbf> <work dir> <output.geojsonseq>
#
# The planet file is larger than a GitHub runner's disk, so it is streamed and never stored. OSM
# files list nodes, then ways, then relations, so the objects a place refers to have already gone
# by when the place is found. That takes three passes:
#   1. the tagged places themselves
#   2. the nodes and ways those places refer to
#   3. the nodes of the ways found in pass 2
set -euo pipefail

source_file=$1
work=$2
output=$3
here=$(cd "$(dirname "$0")" && pwd)

mkdir -p "$work"

stream() {
  case $source_file in
    # The CLI downloads in parallel and retries each part, which one long curl cannot do.
    s3://*) aws s3 cp --no-sign-request --no-progress "$source_file" - ;;
    *) cat "$source_file" ;;
  esac
}

pass() {
  echo "$(date -u +%T) pass $1" >&2
}

# getid exits with 1 when some ids are missing, which is normal: extracts and even the planet hold
# a few dangling references. Real errors exit with 1 as well, so only its message tells them apart,
# and it prints that message only with -v.
get_ids() {
  local ids=$1 out=$2 log="$work/getid.log" status
  set +e
  stream | osmium getid -v --no-progress -F pbf - -i "$ids" -o "$out" --overwrite 2> "$log"
  status=("${PIPESTATUS[@]}")
  set -e
  tail -n 4 "$log" >&2
  if [[ ${status[0]} -ne 0 ]] || { [[ ${status[1]} -ne 0 ]] && ! grep -q 'Did not find [0-9]* object' "$log"; }; then
    echo "reading ids failed: download ${status[0]}, osmium ${status[1]}" >&2
    exit 1
  fi
}

pass 1
stream | osmium tags-filter --no-progress -R -F pbf - nwr/internet_access=wlan,yes,wifi \
  -o "$work/places.osm.pbf" --overwrite

pass 2
osmium cat --no-progress "$work/places.osm.pbf" -f opl | python3 "$here/referenced_ids.py" > "$work/ids2.txt"
get_ids "$work/ids2.txt" "$work/members.osm.pbf"

pass 3
osmium cat --no-progress "$work/members.osm.pbf" -t way -f opl | python3 "$here/referenced_ids.py" > "$work/ids3.txt"
get_ids "$work/ids3.txt" "$work/member-nodes.osm.pbf"

echo "$(date -u +%T) export" >&2
osmium merge --no-progress "$work/places.osm.pbf" "$work/members.osm.pbf" "$work/member-nodes.osm.pbf" \
  -o "$work/wifi.osm.pbf" --overwrite
osmium export --no-progress "$work/wifi.osm.pbf" -o "$output" -f geojsonseq --attributes=type,id --overwrite
