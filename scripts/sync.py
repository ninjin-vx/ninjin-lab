"""Fetch only published portal snapshots, then stage them for static Pages deployment."""
import json, os, time, urllib.request, urllib.parse
from pathlib import Path

LANGS = ('jp', 'en', 'cn')
url = os.environ.get('PORTAL_URL', '').strip()
parsed = urllib.parse.urlparse(url)
if (parsed.scheme != 'https' or parsed.hostname != 'script.google.com'
        or not parsed.path.startswith('/macros/s/') or not parsed.path.endswith('/exec')
        or parsed.query or parsed.fragment or parsed.username or parsed.password):
    raise SystemExit('Set repository variable PORTAL_URL to the existing public Apps Script /exec URL, without parameters.')

def fetch(lang):
    target = url + '?' + urllib.parse.urlencode({'format': 'mirror', 'lang': lang})
    req = urllib.request.Request(target, headers={'Accept': 'application/json', 'User-Agent': 'NinjinLabMirror/1.0'})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=120) as response:
                payload = response.read(8*1024*1024+1)
                if len(payload) > 8*1024*1024:
                    raise ValueError('Snapshot too large')
                data = json.loads(payload)
            if not isinstance(data, dict) or not all(isinstance(data.get(k), list) for k in ('tasks','archive','categories')) or not isinstance(data.get('updatedAt'),str):
                raise ValueError('Unexpected response schema')
            if not all(isinstance(t,dict) and isinstance(t.get('title'),str) and t.get('rank') in range(4) and isinstance(t.get('links'),list) for t in data['tasks']):
                raise ValueError('Invalid tasks')
            if not all(isinstance(t,dict) and isinstance(t.get('links'),list) and isinstance(t.get('category'),str) for t in data['archive']):
                raise ValueError('Invalid archive')
            if not all(isinstance(t,dict) and isinstance(t.get('id'),str) and isinstance(t.get('label'),str) for t in data['categories']):
                raise ValueError('Invalid categories')
            return data
        except Exception as error:
            if attempt == 2:
                raise RuntimeError(f'Failed snapshot for {lang}: {type(error).__name__}') from None
            time.sleep(3 * (attempt+1))

# No commit of data to Git history; a failed fetch prevents any new deployment.
snapshots = {lang: fetch(lang) for lang in LANGS}
folder = Path(__file__).resolve().parents[1] / 'site' / 'data'
folder.mkdir(parents=True, exist_ok=True)
for lang, data in snapshots.items():
    (folder / f'{lang}.json').write_text(json.dumps(data, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    print(f'{lang}: {len(data["tasks"])} tasks, {len(data["archive"])} archive rows')
