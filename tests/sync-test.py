import os,json,tempfile,pathlib,shutil,runpy,sys
from unittest.mock import patch
from urllib.parse import urlparse,parse_qs
from io import BytesIO
src=pathlib.Path(__file__).resolve().parents[1]/'scripts'/'sync.py'
ID='00000000-0000-4000-8000-000000000001'
OTHER='00000000-0000-4000-8000-000000000002'
def execute(mode='normal',dry=False):
    with tempfile.TemporaryDirectory() as d:
        root=pathlib.Path(d); (root/'scripts').mkdir(); shutil.copy(src,root/'scripts/sync.py')
        calls=[]
        def fake(req,**kw):
            if '/rest/v1/rpc/' in req.full_url:
                calls.append(json.loads(req.data)); assert req.get_method()=='POST'
                if mode=='db_failure': raise OSError('test')
                return BytesIO(b'null')
            lang=parse_qs(urlparse(req.full_url).query)['lang'][0]
            task={'id':OTHER if mode=='mismatch' and lang=='cn' else ID,'title':lang,'status':'Planned','rank':1,'category':'Test','notes':'','links':[]}
            if mode=='missing':task.pop('id')
            tasks=[] if mode=='empty' else [task]
            if mode=='duplicate':tasks+=[task.copy()]
            return BytesIO(json.dumps({'tasks':tasks,'archive':[{'private_unused':'should not be copied'}],'updatedAt':'2026-12-25 12:00','sourceVersion':'changed' if mode=='changed' and lang=='cn' else 'same'}).encode())
        ok=mode=='normal'
        env={'PORTAL_URL':'https://script.google.com/macros/s/test/exec','SUPABASE_URL':'https://test.supabase.co','SUPABASE_SERVICE_ROLE_KEY':'fake'}
        if mode=='no_credentials':env['SUPABASE_SERVICE_ROLE_KEY']=''
        with patch.dict(os.environ,env),patch.object(sys,'argv',['sync.py']+(['--dry-run'] if dry else [])),patch('urllib.request.urlopen',fake),patch('time.sleep'):
            try:runpy.run_path(str(root/'scripts/sync.py'))
            except SystemExit as e:
                if dry and ok:assert e.code==0
                else:assert not ok
            except RuntimeError:assert not ok
            else:assert ok and not dry
        folder=root/'site/data'
        if ok and not dry:
            assert calls==[{'p_ids':[ID]}]
            for lang in ('jp','en','cn'):
                data=json.loads((folder/f'{lang}.json').read_text())
                assert 'archive' not in data and data['tasks'][0]['id']==ID
        else:
            assert not folder.exists()
            if mode!='db_failure':assert not calls
execute();execute(dry=True)
for m in ('mismatch','missing','empty','duplicate','changed','no_credentials','db_failure'):execute(m)
print('PASS: registry call, dry run, invalid and changing snapshots, credential failure, and database failure; no live endpoints called.')
