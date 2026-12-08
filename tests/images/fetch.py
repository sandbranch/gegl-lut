#!/usr/bin/env python3
# Downloads the photos listed in manifest.json from Wikimedia Commons into
# this folder, as 1920 pixel wide renditions (or the original when it is
# narrower). They are for the screenshots of tests/gui/shots.sh. All are
# CC0 or public domain: manifest.json names the author, license and page
# of each (the license was read on each page). They stay out of git to
# keep the repository small; this script makes the same set anywhere.
#   tests/images/fetch.py
#   tests/images/fetch.py --width 3840
#
# Copyright 2026 David
# SPDX-License-Identifier: LGPL-3.0-or-later
import json
import os
import sys
import time
import urllib.parse
import urllib.request

here = os.path.dirname(os.path.abspath(__file__))
width = int(sys.argv[sys.argv.index('--width') + 1]) if '--width' in sys.argv else 1920
UA = {'User-Agent': 'sandbranch-gui-shots/0.1 (test photos for GIMP screenshots)'}


def get(url, timeout=120):
    # (Commons answers 429 to quick repeats: wait and try again)
    for wait in (0, 10, 60):
        time.sleep(wait)
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=timeout).read()
        except urllib.error.HTTPError as e:
            if e.code != 429:
                raise
            err = e
    raise err


for photo in json.load(open(os.path.join(here, 'manifest.json'))):
    path = os.path.join(here, photo['file'])
    if os.path.exists(path):
        continue
    params = dict(action='query', format='json', titles=photo['title'], prop='imageinfo',
                  iiprop='url|size', iiurlwidth=width)
    pages = json.loads(get('https://commons.wikimedia.org/w/api.php?' + urllib.parse.urlencode(params)))
    info = next(iter(pages['query']['pages'].values()))['imageinfo'][0]
    url = info['url'] if info['width'] <= width else info.get('thumburl', info['url'])
    data = get(url, 300)
    with open(path + '.part', 'wb') as f:
        f.write(data)
    os.rename(path + '.part', path)
    print('%-26s %6d kB  %s (%s)' % (photo['file'], len(data) // 1024, photo['author'][:40], photo['license']))
    time.sleep(3)
