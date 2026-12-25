# openwifi-osm-data

Weekly-built worldwide WiFi hotspot tiles for the OpenWifi Android app, derived from OpenStreetMap.

Each place tagged `internet_access=wlan` or `internet_access=yes` is written to the tile
(zoom 12) that contains its centre point, as `tiles/12/{x}/{y}.json`. A `manifest.json`
at the root records when the data was built and how many places it holds.

## Data and attribution

The data is derived from OpenStreetMap and is licensed under the
[Open Database License](https://opendatacommons.org/licenses/odbl/1.0/).

© OpenStreetMap contributors. Derived data must keep this attribution and the same license.

## Build

The workflow in `.github/workflows/build.yml` covers the whole world. It reads the weekly planet file
from the [OpenStreetMap mirror on AWS](https://registry.opendata.aws/osm/), and
`scripts/extract_wifi.sh` filters it with `osmium-tool` while it streams, because the file (about
100 GB) does not fit on the runner. `scripts/build_tiles.py` then writes the tiles, and the `site/`
folder is published with GitHub Pages.

The app treats a tile without a file as a tile without places. A build that fails or finds fewer than
300,000 places is therefore not published, and the previous tiles stay online.

Run it by hand from the Actions tab (`workflow_dispatch`), or wait for the weekly schedule.

## Local test

Any smaller extract works in place of the planet file, for example a country from Geofabrik:

```
scripts/extract_wifi.sh path/to/country.osm.pbf data data/country.geojsonseq
python3 scripts/build_tiles.py --out site data/country.geojsonseq
```
