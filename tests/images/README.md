# Test photos

`fetch.py` downloads the photo that `tests/gui/shots.sh` opens for the
screenshot in docs/, from Wikimedia Commons. It is CC0 (the license
was read on its Commons page; `manifest.json` has author, license and
page). It stays out of git to keep the repository small; `fetch.py`
makes the same set anywhere.

    tests/images/fetch.py

| File | What | Author | License |
|---|---|---|---|
| baita-segantini.jpg | [Baita Segantini](https://commons.wikimedia.org/wiki/File:Baita_Segantini_(238530099).jpeg), a hut below the Pale di San Martino and its reflection | Fabrizio Lunardi | CC0 |

Without it the GUI test uses a color gradient of its own. No other
photos are used by the tests, and the user's own photos never.
