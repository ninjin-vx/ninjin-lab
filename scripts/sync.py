"""Stage only the Roadmap snapshots. IDs are persisted in the source sheet, never derived from title or row position."""
import argparse, json, os, time, urllib.request, urllib.parse, uuid
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('--dry-run',action='store_true',help='Validate snapshots without touching Supabase or staging Pages files')
args=parser.parse_args()
LANGS=('jp','en','cn')
url=os.environ.get('PORTAL_URL','').strip()
parsed=urllib.parse.urlparse(url)
if (parsed.scheme!='https' or parsed.hostname!='script.google.com' or not parsed.path.startswith('/macros/s/') or not parsed.path.endswith('/exec') or parsed.query or parsed.fragment or parsed.username or parsed.password):
    raise SystemExit('Invalid PORTAL_URL')
def fetch(lang):
    target=url+'?'+urllib.parse.urlencode({'format':'roadmap-v2','lang':lang})
    req=urllib.request.Request(target,headers={'Accept':'application/json','User-Agent':'NinjinLabMirror/2.0'})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req,timeout=120) as response:
                payload=response.read(8*1024*1024+1)
            if len(payload)>8*1024*1024: raise ValueError('Too large')
            raw=json.loads(payload)
            if not isinstance(raw,dict) or not isinstance(raw.get('tasks'),list) or not isinstance(raw.get('updatedAt'),str) or not isinstance(raw.get('sourceVersion'),str) or not raw['sourceVersion']: raise ValueError('Invalid snapshot')
            tasks=[];seen=set()
            for t in raw['tasks']:
                ident=str(uuid.UUID(t['id']))
                if ident in seen or not isinstance(t['title'],str) or type(t['rank']) is not int or t['rank'] not in range(4) or not isinstance(t['links'],list): raise ValueError('Invalid task or duplicate ID')
                seen.add(ident); tasks.append({k:t[k] for k in ('rank','title','status','category','notes','links')}|{'id':ident})
            if not tasks or len(tasks)>1000: raise ValueError('Too many tasks')
            return {'tasks':tasks,'updatedAt':raw['updatedAt'],'partial':bool(raw.get('partial')),'sourceVersion':raw['sourceVersion']}
        except Exception as error:
            if attempt==2: raise RuntimeError(f'Failed snapshot {lang}: {type(error).__name__}') from None
            time.sleep(3*(attempt+1))
snapshots={lang:fetch(lang) for lang in LANGS}
ids={t['id'] for t in snapshots['jp']['tasks']}
if any({t['id'] for t in v['tasks']}!=ids for v in snapshots.values()): raise SystemExit('Task IDs differ between languages; retry after source edits finish.')
if len({v['sourceVersion'] for v in snapshots.values()})!=1: raise SystemExit('Source changed between language fetches; retry after edits finish.')
if args.dry_run:
    print(f'DRY RUN PASS: {len(ids)} task IDs; no database or Pages writes')
    raise SystemExit(0)
# Public URL is safe; legacy service_role JWT stays ONLY in GitHub Actions Secrets.
sb=os.environ.get('SUPABASE_URL','').rstrip('/')
key=os.environ.get('SUPABASE_SERVICE_ROLE_KEY','')
if not sb or not key: raise SystemExit('Supabase credentials required for deploy; use --dry-run to test without writing.')
if sb:
    from re import fullmatch
    if not fullmatch(r'https://[a-z0-9-]+\.supabase\.co',sb): raise SystemExit('Invalid SUPABASE_URL')
    req=urllib.request.Request(sb+'/rest/v1/rpc/nl_sync_tasks',data=json.dumps({'p_ids':sorted(ids)}).encode(),headers={'apikey':key,'Authorization':'Bearer '+key,'Content-Type':'application/json'},method='POST')
    try:
        with urllib.request.urlopen(req,timeout=30) as r: r.read(1024)
    except Exception as error: raise RuntimeError(f'Task registry sync failed: {type(error).__name__}') from None
folder=Path(__file__).resolve().parents[1]/'site'/'data'
folder.mkdir(parents=True,exist_ok=True)
for lang,data in snapshots.items():
    (folder/f'{lang}.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    print(f'{lang}: {len(data["tasks"])} tasks')
