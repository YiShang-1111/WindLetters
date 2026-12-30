'use strict';
const pieces={"wasm": [["8ca33b45b805e7f55b6eca6d15d53f8294490b6be9a1fd55e5305d22436d2162", 1300887, 4194304], ["e4ee3e01eafc601a24da28cd18d5499de49650c310b3542349273aa49f03a486", 1180477, 4194304], ["513830eb9387e213283207f9b47ef32180b912c27f296c12e42a84e345e9b969", 1088636, 4194304], ["a5b70fbb98c07f273267e0dea7cfc90be02c665edb43be6c6cb95a76441fd542", 858057, 4194304], ["4321874ebd7258ca0170b77c2a454c2b82f9d1ad5b4c32d706660eff1e986106", 792561, 4194304], ["366a540e53dda3cfa2778bf83a4d9f9c5a753363050e4677a11692ac90bced1d", 957844, 4194304], ["0d7a94c0832e31c86fad1ce29fa844f3dade5ebd1089ad7b42a07f3142e68aca", 778459, 4194304], ["124a734e2c06ee455d0f316ae68b453b639adc6879c8c2b82e1b57ffc8b7145f", 1048349, 4194304], ["8ac9ef12f97a0b3a4439d66e226a701ca9307f34d6e7689d394ee72aa63b0e06", 1383037, 4194304], ["d802f28be78e060210f9e2cc05d7c98e1b7ec02a3e041fcd723670c66dd5063e", 732314, 1766018]], "pck": [["8349e2183c3095f70d16bbcfa2244f247927e607a5e3c9c837b435d036c15664", 4194304, 4194304], ["d7cdee60693164c536fd726349536a0f5ecac8b94abc7376b501b87cfc485f95", 4194304, 4194304], ["d395d5a53cff5bcbcc65d48e4229e4601d7bba7b5ad8437f31518b8aab9a1b3e", 4194304, 4194304], ["e959799b0bf50ce0a1fd581c40b2cd4ea2aad01513d065d5e1e13f2ce31ad123", 3257360, 4194304], ["5b5f7611061ef3d6ff10b2a8499a906933b373988a053db3cbfa447e89e8e887", 2003230, 4194304], ["8215f2ca07aa6e1e94ddd5d119261b46ef857ee7d19af579a4f859f6362db238", 481821, 4194304], ["c2bf7acb8f2343cb2451a8331b507c8f727d2f8b20c7e44f29046ce54bbdccdf", 994344, 4194304], ["5f19a9e08b3529a0a561f2c9adb7a448c048a0d1f90e0bd1a54755ebaea4b882", 3410610, 4194304], ["3d796d00b6fdd707f446795ef5f6d1f5835daef9d8de60ee9cebf53a69d6d7eb", 2622348, 4194304], ["efe215b1786fd215657ec0e67064c91f6b9759e88ef87a60498cacc89e500072", 3817730, 4194304], ["48470c68d1c8bf7bcd98bfb5a40862444ea27cd64daa9221043a8d0cf4044874", 2883751, 4194304], ["d5997f8849c8d42226c0d8dc7aaf82ea29300f5961924e9064b8ed0f7d9c4dec", 2953623, 4194304], ["61b1750ec2d860e21abbbb298a79cae38d0a1054ea904c82b81af8cc07913fef", 3690775, 4194304], ["037db08f60e51f76398d1923c6ebfd884d41392cc9cd53fa84b97c7c97cfae48", 2086450, 4194304], ["7acdc9ffb316c05a769338b613214afad57b016a121764b0270b44eb13432669", 3512401, 4194304], ["a4c92e50e585ce81cffe14af06dfab0dd02e9e30dbf5e69816d569e277bc370b", 3159216, 4194304], ["458e8be49f90dc97b26f5fbf3951e71c1d7103d0c5f9cc4de7e25cf9b1c408df", 2750338, 4194304], ["082c6bd7cabe0006374f08a2202ce921d88f248c95e62ebfc5debfaaa45e6552", 2993259, 4194304], ["081b182297f40b654688ce81b9b3172ddf19b38b232891ab476639c74305b970", 3079926, 4194304], ["396266f2dbb75673a77c4fa520d4b2c19c6843052ca70726270570c8ccec32df", 3009248, 4194304], ["c8fea87cbcc35faf22f3ed9190d2e3519d1905df4b222940622207ef745cc7a6", 2938909, 4194304], ["dc1b70de1913b23e9c7e026c9df0e5ae1b0ffd69e050b3d49939111cc8828d2a", 2964092, 4194304], ["b21692ef48e49a10a1dc3ec8fd9bfef3e610d54d25bc805522e1096a3b261f53", 3097453, 4194304], ["13e2af08866da355e9805726a8534d4e72a49db7b6a5a73b7327de6561de9ade", 3115609, 4194304], ["d38dc35cd1c771ff495352c42a4d24ec40341c918be29d12588a1343a6270e2e", 3057599, 4194304], ["55651fd7aff03361d3773bd4e97aeea6a7743a2112b1636f578bd82a0d773535", 3062252, 4194304], ["2663c09164044d3c9ab9132642a2d26d54abfdbe37da50bee8bb6648deab8e00", 3037391, 4194304], ["6862376be9fdf003519a3c583017de17787800c7a23003ba098b294737f69449", 2571048, 4194304], ["ec0e0eb881e6aabcdd9ca3a7a5783599785101954973b469d082763455f15ab4", 1641954, 4194304], ["a9d5ad6afa481004a555a9f37177c6dff55ea96cb47837e4f450f0e265b047c0", 2475842, 4194304], ["6a1ac75267182955d56f183e77a13be6aeecf021bebec4b86e542dd935bd80ce", 3344063, 4194304], ["0d50404a87321b94bcef26dd84ee565b9803be7fe404d967cf1f36ed9ff27805", 2903427, 4194304], ["9350c0168415eb09cb14b088e2c22e89b5e34d2633081e184d93034a9c063bc9", 1514964, 4194304], ["b39a6ae5eb7dc082061e86cbe1b25f9200b729d088dcad58fb69994228324a2f", 1787213, 4194304], ["9895e494d753cf0ac17e02356e3271cdb0a2613e24e3f0c75a8b945efdf02cb3", 32946, 75239]]};
const totals=Object.values(pieces).flat();
const bytesTotal=totals.reduce((sum,part)=>sum+part[1],0);
let readyBytes=0,waiting=0,active=0;
const queue=[];
const paint=()=>{
 if(window.state!=='boot')return;
 const percent=Math.floor(100*readyBytes/bytesTotal);
 document.querySelector('#number').textContent=percent+'%';
 document.querySelector('#progress i').style.width=percent+'%';
 document.querySelector('#message').textContent=percent===100?'正在打开旅行手记':(!navigator.onLine?'等待网络恢复':waiting?'正在重试未完成的资源':'正在载入魔法使之国');
 document.querySelector('#note').textContent=percent===100?'正在启动游戏，请稍候。':(readyBytes/1e6).toFixed(1)+' / '+(bytesTotal/1e6).toFixed(1)+' MB · 已完成的分块会在本机缓存';
};
function submit(task){
 return new Promise((resolve,reject)=>{
 const run=()=>{active++;task().then(resolve,reject).finally(()=>{active--;queue.shift()?.()})};
 if(active<5)run();else queue.push(run)
 });
}
const bucket=window.caches?caches.open('windletters-parts-1').catch(()=>null):Promise.resolve(null);
const digest=async data=>Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',data)),b=>b.toString(16).padStart(2,'0')).join('');
async function block([hash,size,raw],output,offset){
 const url=hash+'.bin';
 const cache=await bucket;
 let data;
 if(cache){
  try{const old=await cache.match(url);
   if(old){const test=await old.arrayBuffer();if(test.byteLength===size&&await digest(test)===hash)data=new Uint8Array(test);else await cache.delete(url)}
  }catch{}
 }
 if(data){readyBytes+=size;paint()}
 else{
 data=new Uint8Array(size);let got=0,tries=0;
 for(;;){
 const control=new AbortController();let timer;
 const arm=()=>{clearTimeout(timer);timer=setTimeout(()=>control.abort(),22000)};
 try{
  arm();
  const res=await fetch(url,{signal:control.signal,cache:tries?'reload':'default',headers:got?{Range:'bytes='+got+'-'}:{}});
  if(!res.ok)throw Error('HTTP '+res.status);
  if(res.status===206&&!res.headers.get('content-range')?.startsWith('bytes '+got+'-'))throw Error('Range');
  let skip=res.status===206?0:got;
  const reader=res.body.getReader();
  for(;;){
   const {done,value}=await reader.read();
   if(done)break;arm();
   const i=Math.min(skip,value.length);skip-=i;
   if(got+value.length-i>size){control.abort();throw Error('length')}
   data.set(value.subarray(i),got);got+=value.length-i;readyBytes+=value.length-i;paint();
  }
  if(got!==size)throw Error('short block');
  if(await digest(data)!==hash){readyBytes-=got;got=0;throw Error('invalid block')}
  break;
 }catch(e){
  clearTimeout(timer);
  if(got===size){readyBytes-=got;got=0}
  if(++tries>5&&navigator.onLine)throw e;
  waiting++;paint();
  await new Promise(resolve=>{const done=()=>{clearTimeout(t);window.removeEventListener('online',done);resolve()};const t=setTimeout(done,Math.min(9000,800*2**(tries-1)));window.addEventListener('online',done)});
  waiting--;paint();
 }finally{clearTimeout(timer)}
 }
 if(cache)try{await cache.put(url,new Response(data))}catch{}
 }
 if(size===raw)output.set(data,offset);
 else{
 const stream=new Response(data).body.pipeThrough(new DecompressionStream('gzip')).getReader();
 let at=offset;
 for(;;){const r=await stream.read();if(r.done)break;output.set(r.value,at);at+=r.value.length}
 if(at!==offset+raw)throw Error('Decompression failed')
 }
}
window.wlDownload=async key=>{
 const rows=pieces[key],result=new Uint8Array(rows.reduce((n,b)=>n+b[2],0));
 let offset=0;
 await Promise.all(rows.map(row=>{const pos=offset;offset+=row[2];return submit(()=>block(row,result,pos))}));
 return result;
};