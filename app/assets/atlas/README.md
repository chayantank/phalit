# Atlas asset

`places_ship.sqlite` is the place index the app ships: a subset of GeoNames cities500 with Hindi names, about
15 MB, under CC BY 4.0. It is built by `tools/atlas.py` into `data/geo/`; see `data/geo/SOURCES.md`. After
rebuilding the atlas, copy it here: `cp data/geo/places_ship.sqlite app/assets/atlas/`.

At first run the app copies the asset to its support folder (SQLite needs a real file) and opens it read-only
through the bridge (`atlas_open`). Without the file the app still runs: place search is off and the birth data
dialog asks for latitude, longitude and a UTC offset by hand.
