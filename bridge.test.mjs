import {test} from 'node:test'
import assert from 'node:assert/strict'
import {createServer} from 'node:http'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {mkdtemp,mkdir,writeFile,rm} from 'node:fs/promises'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
import {rank,history} from './bridge.mjs'
function row(text,more={}) {
  return {record:{scope:'global',status:'active',embeddingModel:'openai-compatible/perplexity/pplx-embed-v1-0.6b',text,...more},vector:[1,0]}
}
test('active scope, Unicode, redaction and incompatible embedding models',()=>{
  const rows=[row('Задача token=exampletoken'),row('задача',{scope:'project',projectId:'other'}),
    row('задача',{status:'superseded'}),row('задача',{status:'deleted'}),row('задача',{scope:'project',projectId:'here'})]
  const found=rank(rows,'here','задача',5)
  assert.deepEqual(found.map(r=>r.scope),['global','project'])
  assert(!JSON.stringify(found).includes('exampletoken'))
  assert.equal(rank([row('a'),row('b',{embeddingModel:'other'})],'here','xyz',5,[1,0]).length,1)
})
test('refuse remote endpoints and missing bindings',async()=>{
  assert.equal((await history('abc','q',1,'https://example.org')).state,'nonlocal proxy rejected')
  assert.equal((await history(undefined,'q',1)).state,'no thread binding')
})
test('MCP initialization, search, thread isolation and offline fallback',async t=>{
  const dir=await mkdtemp(join(tmpdir(),'pi-bridge-'))
  t.after(()=>rm(dir,{force:true,recursive:true}))
  const store=join(dir,'.pi/agent/active-memory')
  await mkdir(store,{recursive:true})
  await writeFile(join(store,'vectors.json'),JSON.stringify({version:1,rows:[row('blue parrot')]}))
  const posts=[]
  const server=createServer(async(req,res)=>{
    let body=''
    for await(const part of req) body+=part
    if(req.url==='/__bili/plugin/tool') {
      posts.push(JSON.parse(body))
      res.end(JSON.stringify({ok:true,result:'blue bird'}))
    } else res.end(JSON.stringify({ok:true,conversationId:'mine',sessionId:'s1'}))
  })
  server.listen(0,'127.0.0.1')
  await once(server,'listening')
  t.after(()=>server.close())
  const origin='http://127.0.0.1:'+server.address().port
  const mcp=join(dir,'.pi/agent/npm/node_modules/billion-context/dist')
  await mkdir(mcp,{recursive:true})
  await writeFile(join(mcp,'mcp.js'),'export const resolveProxyOrigin=()=>process.env.BILI_MCP_PROXY')
  const child=spawn(process.execPath,[fileURLToPath(new URL('./bridge.mjs',import.meta.url))],{
    cwd:dir,env:{...process.env,HOME:dir,USERPROFILE:dir,BILI_MCP_PROXY:origin,PI_BRIDGE_EMBEDDINGS:'0'}})
  let out=''
  child.stdout.on('data',d=>out+=d)
  const done=once(child,'close')
  const call=(threadId,limit=2)=>['tools/call',{name:'recall',arguments:{query:'blue',limit},_meta:{threadId}}]
  const requests=[['initialize',{}],['tools/list',{}],call('mine'),call('other'),call('mine',8)]
  child.stdin.end(requests.map(([method,params],id)=>JSON.stringify({jsonrpc:'2.0',id,method,params})).join('\n')+'\n')
  assert.equal((await done)[0],0)
  const replies=out.trim().split('\n').map(line=>JSON.parse(line))
  assert.equal(replies[1].result.tools.length,2)
  const result=i=>JSON.parse(replies[i].result.content[0].text)
  assert.equal(result(2).pi.hits[0].text,'blue parrot')
  assert.equal(result(2).bili.text,'blue bird')
  assert.equal(result(3).bili.state,'thread unavailable')
  assert.equal(result(3).pi.hits.length,1)
  assert.equal(replies[4].error.code,-32602)
  assert.deepEqual(posts,[{conversationId:'mine',nativeCaller:true,tool:'search_context',args:{query:'blue',limit:2}}])
  server.close()
  assert.equal((await history('mine','blue',2,origin)).state,'proxy unavailable')
})
