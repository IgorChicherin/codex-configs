import {spawn} from 'node:child_process'
import {homedir} from 'node:os'
import {join} from 'node:path'
import {setTimeout as wait} from 'node:timers/promises'
import {pathToFileURL} from 'node:url'

const dist=join(homedir(),'.pi/agent/npm/node_modules/billion-context/dist')
const origin='http://127.0.0.1:18787'
async function ready() {
  try {
    const res=await fetch(origin+'/__bili/plugin/manifest',{redirect:'error',signal:AbortSignal.timeout(700)})
    const manifest=await res.json()
    if (!manifest.tools?.anthropic?.some(t=>t.name==='compress')) throw Error('Unexpected service on 18787')
    return true
  } catch(e) {
    if(e.cause?.code==='ECONNREFUSED') return false
    throw e
  }
}
if(!await ready()) {
  const env={}
  for(const name of ['SystemRoot','USERPROFILE','APPDATA','LOCALAPPDATA','TEMP','TMP','PATH','HOMEDRIVE','HOMEPATH','COMSPEC','PATHEXT'])
    if(process.env[name]) env[name]=process.env[name]
  const child=spawn(process.execPath,[join(dist,'index.js'),'start','--host','127.0.0.1','--port','18787','--no-passthrough','--no-auto-update'],
    {env,cwd:dist,detached:true,windowsHide:true,stdio:'ignore'})
  child.unref()
  for(let i=0;i<60 && !await ready();i++) await wait(200)
  if(!await ready()) throw Error('Billion Context unavailable. Run desktop.ps1 -Disable to restore direct routing.')
}
process.env.BILI_MCP_PROXY=origin
if(process.argv.includes('--check')) console.log('Billion Context ready')
else {
  const {runMcpStdio}=await import(pathToFileURL(join(dist,'mcp.js')).href)
  runMcpStdio()
}
