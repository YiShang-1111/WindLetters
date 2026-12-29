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
let tipTimer;
const note=s=>{$('tip').textContent=s;$('tip').hidden=false;clearTimeout(tipTimer);tipTimer=setTimeout(()=>$('tip').hidden=true,4400)};
const end=(message,desc)=>{
 loader.hidden=false;loader.classList.remove('busy');$('progress').hidden=true;$('number').textContent='';
 $('message').textContent=message;$('note').textContent=desc;$('retry').hidden=false;
};
$('retry').onclick=()=>location.reload();
window.wlState=s=>{
 if(wlTest)console.log('WL state '+s);
 if(s!=='play')wlPanel(false);document.body.dataset.screen=s;window.state=s;wlX=wlY=0;WindTouch.setPlaying(s==='play');
 loader.hidden=s!=='loading';
 if(s==='loading'){
  loader.classList.add('busy');$('message').textContent='正在准备魔法使之国的街巷与天空';
  $('number').textContent='';$('note').textContent='首次编译画面可能需要一两分钟。请留在当前页面，等待旅程开始。';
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