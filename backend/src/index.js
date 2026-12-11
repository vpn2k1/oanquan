import {DurableObject} from 'cloudflare:workers';
import {validateRoom,validCode,newCode,hashToken} from './room.js';
const json=(data,status=200)=>Response.json(data,{status,headers:{'Cache-Control':'no-store'}});
export default {async fetch(request,env){
 const url=new URL(request.url);
 if(url.pathname==='/health') return json({ok:true,gameplay:false});
 if(request.method==='POST' && url.pathname==='/rooms'){
  if(Number(request.headers.get('content-length')||0)>2048)return json({error:'tooLarge'},413);
  const raw=await request.text(); if(raw.length>2048)return json({error:'tooLarge'},413);
  let body;try{body=JSON.parse(raw)}catch{return json({error:'invalidJson'},400)}
  if(!validateRoom(body?.playerCount,body?.playerName))return json({error:'invalidRoom'},400);
  for(let i=0;i<3;i++){
   const code=newCode();
   const response=await env.ROOMS.get(env.ROOMS.idFromName(code)).fetch('https://room/create',{method:'POST',body:JSON.stringify({...body,code})});
   if(response.status!==409)return response;
  }
  return json({error:'tryAgain'},503);
 }
 const match=url.pathname.match(/^\/rooms\/([A-Z2-9]{8})\/socket$/);
 if(match && validCode(match[1]) && request.headers.get('Upgrade')?.toLowerCase()==='websocket'){
  return env.ROOMS.get(env.ROOMS.idFromName(match[1])).fetch(request);
 }
 return json({error:'notFound'},404);
}};
export class MatchRoom extends DurableObject {
 constructor(ctx,env){super(ctx,env);this.ctx=ctx;this.sql=ctx.storage.sql;
  this.sql.exec('CREATE TABLE IF NOT EXISTS room (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
 }
 load(){const row=this.sql.exec('SELECT data FROM room WHERE id=1').toArray()[0];return row?JSON.parse(row.data):null;}
 save(room){this.sql.exec('INSERT OR REPLACE INTO room VALUES (1,?)',JSON.stringify(room));}
 async fetch(request){
  const url=new URL(request.url);
  if(url.pathname==='/create' && request.method==='POST'){
   const body=await request.json();
   if(!validateRoom(body.playerCount,body.playerName)||!validCode(body.code))return json({error:'invalidRoom'},400);
   const token=crypto.randomUUID()+crypto.randomUUID();
   const hash=await hashToken(token);
   if(this.load())return json({error:'collision'},409);
   this.save({code:body.code,count:body.playerCount,seats:[{name:body.playerName.trim(),hash}],expires:Date.now()+3600000});
   await this.ctx.storage.setAlarm(Date.now()+3600000);
   return json({matchId:body.code,playerId:0,sessionToken:token},201);
  }
  const room=this.load();
  if(!room||room.expires<Date.now())return json({error:'roomNotFound'},404);
  if(request.headers.get('Upgrade')?.toLowerCase()!=='websocket')return json({error:'upgradeRequired'},426);
  if(this.ctx.getWebSockets().length>=12)return json({error:'roomBusy'},429);
  const pair=new WebSocketPair();
  this.ctx.acceptWebSocket(pair[1]);
  pair[1].serializeAttachment({seat:null,created:Date.now()});
  return new Response(null,{status:101,webSocket:pair[0]});
 }
 snapshot(room,seat,token){return {type:'StateSnapshot',matchId:room.code,revision:0,playerId:seat,sessionToken:token??null,seats:room.seats.map(s=>s.name),playerCount:room.count,state:null};}
 async webSocketMessage(ws,raw){
  const reject=(reason)=>ws.send(JSON.stringify({type:'MoveRejected',matchId:this.load()?.code??'',revision:0,actionId:'',reason}));
  if(typeof raw!=='string'||raw.length>2048){ws.close(1009,'invalid message');return;}
  let m;try{m=JSON.parse(raw)}catch{return reject('invalidJson')}
  const a=ws.deserializeAttachment();
  if(!a||a.seat!==null)return reject('gameplayNotImplemented');
  if(Date.now()-a.created>30000){ws.close(1008,'authentication timeout');return;}
  if(m?.type!=='JoinRoom'&&m?.type!=='PlayerReconnect')return reject('unauthorized');
  const token=m.type==='JoinRoom'?crypto.randomUUID()+crypto.randomUUID():m.sessionToken;
  if(typeof token!=='string'||token.length>128)return reject('unauthorized');
  const hash=await hashToken(token);
  const room=this.load();
  if(!room||room.expires<Date.now()||m.matchId!==room.code)return reject('roomNotFound');
  let seat;
  if(m.type==='JoinRoom'){
   if(!validateRoom(room.count,m.playerName))return reject('invalidName');
   if(room.seats.length>=room.count)return reject('roomFull');
   seat=room.seats.length;room.seats.push({name:m.playerName.trim(),hash});this.save(room);
  }else{
   seat=m.playerId;
   if(!Number.isInteger(seat)||room.seats[seat]?.hash!==hash)return reject('unauthorized');
  }
  for(const other of this.ctx.getWebSockets())if(other!==ws&&other.deserializeAttachment()?.seat===seat)other.close(1008,'replaced');
  ws.serializeAttachment({seat,created:a.created});
  ws.send(JSON.stringify(this.snapshot(room,seat,token)));
  for(const other of this.ctx.getWebSockets()){
   const id=other.deserializeAttachment()?.seat;
   if(other!==ws&&Number.isInteger(id))try{other.send(JSON.stringify(this.snapshot(room,id)))}catch{}
  }
 }
 async alarm(){for(const ws of this.ctx.getWebSockets())ws.close(1000,'room expired');await this.ctx.storage.deleteAll();}
}
