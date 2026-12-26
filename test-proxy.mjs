import {createServer} from 'node:http'
import {randomUUID} from 'node:crypto'
import {once} from 'node:events'
import assert from 'node:assert/strict'
import {history} from './bridge.mjs'
const thread=randomUUID(), base='http://127.0.0.1:18787'
const lengths=[]
const server=createServer(async(req,res)=>{
  let data=''
  for await(const part of req)data+=part
  const body=JSON.parse(data)
  lengths.push(JSON.stringify(body.input).length)
  res.writeHead(200,{'content-type':'application/json'})
  res.end(JSON.stringify({id:'resp_'+randomUUID(),object:'response',model:'gpt-6.3-astra',status:'completed',output:[],usage:{input_tokens:12345,output_tokens:1}}))
})
server.listen(0,'127.0.0.1')
await once(server,'listening')
async function run(){
  const input=Array.from({length:51},(_,i)=>({type:'message',role:i%2?'assistant':'user',content:[{type:i%2?'output_text':'input_text',text:'Row '+i+': '+('test filler blue notebook '+i+' ').repeat(35)}]}))
  const res=await fetch(base+'/bili/http://127.0.0.1:'+server.address().port+'/v1/responses',{method:'POST',headers:{'content-type':'application/json',session_id:thread,'originator':'codex_cli_rs','x-codex-turn-metadata':JSON.stringify({thread_id:thread})},body:JSON.stringify({model:'gpt-6.3-astra',stream:false,instructions:'Synthetic adapter test',input})})
  if(!res.ok)throw Error('Local test upstream '+res.status+' '+(await res.text()).slice(0,120))
  await res.text()
}
async function call(tool,args){
  const res=await fetch(base+'/__bili/plugin/tool',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({conversationId:thread,nativeCaller:true,tool,args})})
  const data=await res.json()
  console.log(tool,(data.result??data.error??'').slice(0,180))
}
try {
  await run()
  const check=await history(thread,'',2,base)
  assert.equal(check.state,'connected')
  await call('acp_status',{scope:'uncompressed',view:'messages'})
  await call('compress',{content:'m00001-m00020 Synthetic fixture\nBILI_TEST_OK blue notebook repeated filler rows 0 through 19.'})
  const found=await history(thread,'BILI_TEST_OK',2,base)
  console.log('Recall',found.state,found.text?.includes('BILI_TEST_OK'))
  await run()
  console.log('Input characters',lengths)
  assert(found.text?.includes('BILI_TEST_OK') && lengths[1]<lengths[0])
} finally {server.closeAllConnections();server.close()}
