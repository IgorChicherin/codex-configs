import json, subprocess, threading, sys
p = subprocess.Popen(['pwsh','-NoProfile','-Command','codex app-server'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,encoding='utf-8')
def send(method, params, i=None):
    msg=dict(method=method,params=params)
    if i is not None: msg['id']=i
    print(json.dumps(msg),file=p.stdin,flush=True)
def receive(i):
    for line in p.stdout:
        msg=json.loads(line)
        if msg.get('id')==i:
            if 'error' in msg: raise ValueError(msg['error'])
            return msg['result']
    raise RuntimeError('No response')
timer=threading.Timer(25,p.kill)
timer.start()
try:
    send('initialize',{'clientInfo':{'name':'config_check','version':'1.0'}},1)
    receive(1)
    send('initialized',{})
    send('skills/list',{'forceReload':True},2)
    data=receive(2)['data'][0]
    wanted=set('caveman grilll grill-with-me grill-me grill-with-docs grilling domain-modeling lplan ponytail:ponytail'.split())
    found={s['name'] for s in data['skills'] if s.get('enabled',True)}
    print('Detected:',sorted(wanted & found),'Missing:',sorted(wanted-found),'Skill errors:',len(data.get('errors',[])))
    if wanted-found: sys.exit(1)
    send('mcpServerStatus/list',{},3)
    servers=receive(3)['data']
    tools=next((set(s['tools']) for s in servers if s['name']=='pi_bridge'),set())
    print('Bridge tools:',sorted(tools))
    if not {'bridge_status','recall'} <= tools: sys.exit(1)
finally:
    p.stdin.close()
    timer.cancel()
    p.wait(timeout=8)
from pathlib import Path
import tomllib
repo = Path(__file__).resolve().parent
pi = repo.parent / 'pi-configs/pi/.pi/acp.json'
roles = json.loads(pi.read_text(encoding='utf-8-sig'))['delegate']['agents'] if pi.exists() else {}
for name in ('researcher','worker','reviewer','planner','oracle'):
    src = repo / 'agents' / (name + '.toml')
    dest = Path.home() / '.codex/agents' / src.name
    profile = tomllib.loads(dest.read_text(encoding='utf-8'))
    if profile != tomllib.loads(src.read_text(encoding='utf-8')) or profile['name'] != name:
        sys.exit(f'Agent mismatch: {name}')
    if roles and 'openai/' + profile['model'] != roles[name]['model']:
        sys.exit(f'Pi model mismatch: {name}')
    print(name, profile['model'])
