'use strict';
// F3 reveals local performance only. No measurements leave the device.
const meter=document.createElement('output');
meter.id='meter';
meter.hidden=true;
document.body.appendChild(meter);
let chip='';
function adapter(){
 if(chip)return chip;
 const gl=canvas.getContext('webgl2');
 const info=gl?.getExtension('WEBGL_debug_renderer_info');
 const raw=info?gl.getParameter(info.UNMASKED_RENDERER_WEBGL):'WebGL 2';
 chip=raw.replace(/^ANGLE \([^,]*, /,'').split(' Direct3D')[0].split(' (0x')[0].slice(0,54);
 return chip;
}
window.wlReport=(cost,scale)=>{
 if(meter.hidden)return;
 const rate=Math.round(1000/Math.max(1,cost));
 const size=[Math.round(canvas.width*scale),Math.round(canvas.height*scale)].join(' × ');
 meter.textContent=rate+' FPS · '+cost.toFixed(1)+' ms · '+size+'\n'+adapter()
};
window.addEventListener('keydown',e=>{
 if(e.code==='F3'&&!e.repeat){
  e.stopImmediatePropagation();e.preventDefault();
  meter.hidden=!meter.hidden;
  if(!meter.hidden)meter.textContent='正在测量本机帧耗时…';
 }
},true);

const $=id=>document.getElementById(id),canvas=$('canvas'),loader=$('loading');
window.wlPhone=WindTouch.enabled;
window.wlX=window.wlY=0;
window.wlTest=new URLSearchParams(location.search).get('test')==='1';
document.body.classList.toggle('mobile',wlPhone);
window.wlMode=0;
try{wlMode=Number(localStorage.getItem('wl-mode'))||0}catch{}
if(![0,1,2].includes(wlMode))wlMode=0;
const choose=$('quality');
choose.value=String(wlMode);
choose.onchange=()=>{wlMode=Number(choose.value);try{localStorage.setItem('wl-mode',wlMode)}catch{}adjust();canvas.focus()};
function adjust(){
 const ratio=Math.min(2.6,Math.max(1.22,innerWidth/innerHeight));
 const h=Math.min(innerHeight,innerWidth/ratio), w=h*ratio;
 const low=navigator.deviceMemory&&navigator.deviceMemory<=4;
 const cap=wlPhone?[low?1100000:1600000,880000,2400000][wlMode]:[low?2400000:4150000,2100000,8300000][wlMode];
 const scale=Math.min((devicePixelRatio||1)*(!wlPhone&&wlMode===2?1.2:1),Math.sqrt(cap/(w*h)),(wlPhone?2560:4096)/w);
 const x=Math.max(2,Math.round(w*scale/2)*2),y=Math.max(2,Math.round(h*scale/2)*2);
 if(x!==canvas.width||y!==canvas.height){canvas.width=x;canvas.height=y}
 canvas.style.width=w+'px';canvas.style.height=h+'px'
}
adjust();window.addEventListener('resize',adjust);
window.wlPanel=open=>{
 document.body.classList.toggle('panel',open);
 if(open){WindTouch.release();if(document.pointerLockElement)document.exitPointerLock()}
};
window.wlFullscreen=()=>{
 if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});
 else if(document.documentElement.requestFullscreen)document.documentElement.requestFullscreen().catch(()=>note('请使用浏览器全屏选项'));
 else note('当前浏览器不支持全屏');
};
window.state='boot';
// Generated from the runtime's exact first-visit shader pairs. Use the same WebGL2
// context as the game and reuse only exact matches, never external shader binaries.
const wlMaterialPack = {"name": "warm50.bin", "count": 400, "size": 275356, "sha": "7a3b3e08302f02f09488576924ab8de1582ccbcec00fb0e08f1a0f4653dfc1a8"};
const wlTrace = (...args)=>{if(wlTest)console.log('[warm]',...args)};
function wlSceneShader(source){
 if(!source.startsWith('#version 300 es\n')||!source.includes('#define MAX_FORWARD_LIGHTS ')||!source.includes('DISABLE_LIGHT_AREA'))return source;
 // This build contains directional and omni lights. No area, spot or baked maps.
 let flags='';
 for(const name of ['DISABLE_LIGHT_AREA','DISABLE_LIGHT_SPOT','DISABLE_LIGHTMAP']){
  if(!source.includes('#define '+name))flags+='#define '+name+'\n';
 }
 return flags ? source.replace('#version 300 es\n','#version 300 es\n'+flags) : source;
}
function wlCanWarm(){
 if(wlPhone||(navigator.deviceMemory||8)<6||(navigator.hardwareConcurrency||4)<4)return false;
 try{if(sessionStorage.getItem('wl-skip-warm')==='1')return false}catch{}
 return true
}
let warmSources;
async function fetchSources(){
 if(!wlCanWarm()||!window.DecompressionStream||!window.crypto?.subtle)return;
 const res=await fetch(wlMaterialPack.name);
 if(!res.ok)return;
 const buf=await res.arrayBuffer();
 if(buf.byteLength!==wlMaterialPack.size||await digest(buf)!==wlMaterialPack.sha)return;
 const packed=new Blob([buf]).stream().pipeThrough(new DecompressionStream('gzip'));
 const list=await new Response(packed).json();
 if(!wlWarmIssued)warmSources=list;
}
let wlWarmIssued=false,wlPool=null;
// Store pairs by exact source strings, only for scene programs from this context.
// WebGL still receives ordinary shader compilation requests and owns all resources.
function wlSubmit(gl,shader,raw){
 const source=wlSceneShader(raw);
 gl.shaderSource(shader,source);
 if(wlPool&&wlPool.gl===gl)wlPool.code.set(shader,source)
}
function wlAttach(gl,program,shader){
 gl.attachShader(program,shader);
 if(!wlPool||wlPool.gl!==gl)return;
 let pair=wlPool.attachments.get(program);
 if(!pair)wlPool.attachments.set(program,pair=[]);
 pair.push(wlPool.code.get(shader));
}
function wlLink(gl,table,id){
 const original=table[id];
 const pool=wlPool;
 if(pool&&pool.gl===gl){
  const pair=pool.attachments.get(original);
  if(pair&&pair.length===2){
   const [a,b]=pair;
   const [vs,key]=pool.lookup.has(a)?[a,b]:[b,a];
   const m=pool.lookup.get(vs);
   const cached=m?.get(key);
   if(cached){
    m.delete(key);
    if(!m.size)pool.lookup.delete(vs);
    if(gl.getProgramParameter(cached,gl.LINK_STATUS)){
     // Preserve the engine's numeric handle and uniform bookkeeping.
     Object.assign(cached,original);
     table[id]=cached;
     pool.live.delete(cached);
     gl.deleteProgram(original);
     pool.hits++;
     if(!pool.live.size)releaseMaterials();
     return cached
    }
   }
  }
 }
 gl.linkProgram(original);
 return original
}
function releaseMaterials(){
 const pool=wlPool;
 if(!pool)return;
 wlPool=null;
 clearTimeout(pool.timeout);
 wlTrace('matched',pool.hits,'unused',pool.live.size);
 for(const p of pool.live)pool.gl.deleteProgram(p);
 pool.live.clear();
 pool.lookup.clear()
}
// Keep only the few flight and gate pairs encountered after the player can move.
function wlAfterStart(){
 const pool=wlPool;
 if(!pool||pool.playing)return;
 pool.playing=true;
 wlTrace('at start',pool.hits,'pending',pool.live.size);
 if(pool.live.size>48||pool.hits===0)releaseMaterials();
 else{
  // Drop transient references retained by live shader handles during startup.
  pool.code=new WeakMap();
  pool.attachments=new WeakMap()
 }
}
canvas.addEventListener('webglcontextlost',()=>{
 if(wlWarmIssued){
  try{sessionStorage.setItem('wl-skip-warm','1')}catch{}
  releaseMaterials()
 }
});
function warmMaterials(){
 if(wlWarmIssued)return;
 wlWarmIssued=true;
 const provider=warmSources;warmSources=null;
 if(!provider)return;
 const gl=canvas.getContext('webgl2');
 const ext=gl?.getExtension('KHR_parallel_shader_compile');
 if(!ext||gl.isContextLost())return;
 const [text,programs]=provider;
 const pool={gl,live:new Set(),lookup:new Map(),code:new WeakMap(),attachments:new WeakMap(),hits:0};
 const start=performance.now();
 wlPool=pool;
 try{
  for(const parts of programs){
   const p=gl.createProgram();
   if(!p)break;
   pool.live.add(p);
   const pair=parts.map(ids=>wlSceneShader(ids.map(id=>text[id]).join('')));
   for(let i=0;i<2;i++){
    const shader=gl.createShader(i?gl.FRAGMENT_SHADER:gl.VERTEX_SHADER);
    if(!shader)throw Error('WebGL memory');
    try{
     gl.shaderSource(shader,pair[i]);
     gl.compileShader(shader);
     gl.attachShader(p,shader);
    }finally{gl.deleteShader(shader)}
   }
   gl.linkProgram(p);
   let map=pool.lookup.get(pair[0]);
   if(!map)pool.lookup.set(pair[0],map=new Map());
   map.set(pair[1],p)
  }
  gl.flush();
  wlTrace('submitted',pool.live.size,performance.now()-start);
  pool.timeout=setTimeout(releaseMaterials,180000)
 }catch(e){releaseMaterials();wlTrace('fallback',String(e))}
}
fetchSources().catch(()=>{});
let tipTimer;
const note=s=>{$('tip').textContent=s;$('tip').hidden=false;clearTimeout(tipTimer);tipTimer=setTimeout(()=>$('tip').hidden=true,4400)};
const end=(message,desc)=>{
 loader.hidden=false;loader.classList.remove('busy');$('progress').hidden=true;$('number').textContent='';
 $('message').textContent=message;$('note').textContent=desc;$('retry').hidden=false;
};
$('retry').onclick=()=>location.reload();
window.wlState=s=>{
 if(wlTest)console.log('WL state '+s);
 if(s==='play')wlAfterStart();
 if(s==='loading'&&!wlWarmIssued)try{warmMaterials()}catch(e){wlTrace('fallback',String(e))}
 if(s!=='play')wlPanel(false);document.body.dataset.screen=s;window.state=s;wlX=wlY=0;WindTouch.setPlaying(s==='play');
 loader.hidden=s!=='loading';
 if(s==='loading'){
  loader.classList.add('busy');$('message').textContent='正在准备魔法使之国的街巷与天空';
  $('number').textContent='';$('note').textContent='首次进入会准备街景、光影和飞行效果，请保持页面打开。';
 }
 if(s==='play'){canvas.focus();note(wlPhone?'左侧移动 · 右侧滑动转向 · 轻触扫帚骑乘':'点击画面锁定视角 · F 骑扫帚 · Esc 松开鼠标或返回菜单')}
 else { $('tip').hidden=true;if(document.pointerLockElement)document.exitPointerLock(); }
};
const keymap={ShiftLeft:'Shift',ControlLeft:'Control',Escape:'Escape',Enter:'Enter',Space:' '};
window.wlKey=(code,down)=>{
 const key=keymap[code]||code.replace(/^(Key|Digit)/,'').toLowerCase();
 canvas.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',{key,code,bubbles:true,cancelable:true,location:code.endsWith('Left')?1:0}));
};
window.wlMenu=()=>{wlKey('Escape',true);setTimeout(()=>wlKey('Escape',false),80)};
window.wlLook=(x,y)=>{wlX+=x*(wlPhone?1.55:.87);wlY+=y*(wlPhone?1.55:.87)};
const lock=canvas.requestPointerLock?.bind(canvas);
// Only request a browser lock inside the player's own click.
canvas.requestPointerLock=()=>{};
let drag=false;
canvas.addEventListener('pointerdown',e=>{
 if(document.body.classList.contains('panel')||wlPhone||state!=='play'||e.button!==0)return;
 drag=true;
 if(lock&&document.pointerLockElement!==canvas){try{lock()?.catch(()=>note('按住鼠标左键拖动视角'))}catch{}}
});
window.addEventListener('pointerup',()=>drag=false);
window.addEventListener('blur',()=>{drag=false});
canvas.addEventListener('mousemove',e=>{
 if(!wlPhone&&state==='play'&&(drag||document.pointerLockElement===canvas)){
  e.stopImmediatePropagation();wlLook(e.movementX,e.movementY);
 }
},true);
canvas.addEventListener('webglcontextlost',()=>end('画面连接中断','请关闭其他占用显存的应用，再重新打开。'));
function start(){
 if(location.protocol==='file:')return end('请通过网页服务打开','电脑上双击「启动网页版.cmd」。手机上请使用电脑显示的局域网网址。');
 if(!window.DecompressionStream||!window.crypto?.subtle)return end('需要新版浏览器','请在最新的 Edge、Chrome 或 Safari 中打开本页。');
 if(typeof Engine==='undefined'||!Engine.isWebGLAvailable(2)||!window.WebAssembly)return end('当前浏览器无法运行游戏','请使用支持 WebGL 2 和 WebAssembly 的浏览器，并启用硬件加速。');
 const engine=new Engine({executable:'index',canvas,canvasResizePolicy:0,focusCanvas:true,
 onExit:()=>end('本次旅行已结束','可重新打开游戏，或关闭此页。')});
 engine.startGame().catch(e=>{console.error(e);end('游戏未能载入','请检查网页服务与可用内存，再重新打开。')});
}
start();