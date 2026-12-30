// Plays both days with scripted players, and fails if the balance is off.
// node check.mjs CORE BIOS ROM SYM [MODEL]
// Plays JOBS days at once (as many as there are idle cores, from 4 to 10, unless you say). ONLY=1 plays one part, while tuning; WHO=clumsy plays players with that in their name.
// The players read the game's memory, so they show whether the game is balanced,
// not whether a person can follow it.
import fs from 'fs';
import os from 'os';
import {execFile} from 'child_process';
const [CORE,BIOSF,ROMF,SYMF,MODEL='toshiba-hx-10']=process.argv.slice(2);
const m=await import(CORE.replace(/\/?$/,'/')+'emu198x_fleet_web.js');
await m.default({module_or_path:fs.readFileSync(CORE.replace(/\/?$/,'/')+'emu198x_fleet_web_bg.wasm')});
const BIOS=fs.readFileSync(BIOSF), ROM=fs.readFileSync(ROMF);
const sym=Object.fromEntries([...fs.readFileSync(SYMF,'utf8').matchAll(/^(\w+) = \$([0-9A-F]+)/gm)].map(x=>[x[1],parseInt(x[2],16)]));
const make=()=>{const f=new m.Fleet('msx',MODEL);f.firmware('msx1-bios',BIOS);f.load('cartridge-1',ROM);f.boot();return f};
const byte=(f,n)=>f.readMemory(sym[n],1)[0], word=(f,n)=>{const b=f.readMemory(sym[n],2);return b[0]+256*b[1]};
const line=(f,i)=>{const b=f.readMemory(sym.LINEA+i*32,32),t=b[20];return{move:b[4],off:b[17],pend:b[26],cis:b[9],runs:b[18],down:t?b[8]:b[7],up:t?b[7]:b[8]}};
const queues=f=>[...f.readMemory(sym.queues,32)].filter((_,i)=>i%8===0), fronts=f=>[...f.readMemory(sym.queues,32)].filter((_,i)=>i%8===1).map(x=>x&127);

// Should this line go now? need is what the gauge shows: 6 for the trip and 2 for each person going up, less 2 for each coming down.
const need=l=>Math.max(0,2*l.up+6-2*l.down), cross=(st,i)=>Math.max(...[i*2,i*2+1].map(q=>st.Q[q]?st.F[q]:0));
const ready=l=>!l.move&&!l.off&&!l.pend&&l.up+l.down>0;
const rules={
  atonce:()=>true,                                                        // goes whenever anyone's aboard
  full:(l,st,i)=>l.up===3&&l.down===3,                                    // only ever goes full
  thrifty:(l,st,i)=>{                                                     // full cars, free trips, and water kept for a train that's nearly due
    const h=7+st.t/480, soon=[8,10,12,14,16].some(t=>t>h&&t-h<1), age=cross(st,i);
    if(l.up===3||need(l)===0&&l.down>=2) return true;
    if(l.up&&!st.Q[i*2]) return true;                                     // nobody else is coming up
    if(age>=60) return age>72||l.cis-need(l)>=(soon?12:0);
    return l.down>=2&&need(l)<=2&&!soon;
  },
};
const send=(lines,rule)=>(st,s)=>{
  const go=lines.filter(i=>ready(st.L[i])&&need(st.L[i])<=st.L[i].cis&&rules[rule](st.L[i],st,i));
  if(!go.length) return {line:lines.includes(st.sel)?st.sel:lines[0]};
  const i=go.includes(st.sel)?st.sel:go[0]; return {line:i,go:true};
};
const mash=()=>(st,s)=>({line:Math.floor(st.t/60)%2,go:st.t%20<3});        // presses without looking

let crowded=0;
function play(s,day,pre,perk=0){
  const f=make(); let n=pre; while(n--)f.step();
  const k=['space','up'][day-1]; f.key(k,true); f.step();f.step();f.step(); f.key(k,false);
  for(let i=0;i<5;i++) f.step();
  if(day>1){const c=perk===1?'left':'right'; for(let i=0;i<30;i++) f.step(); f.key(c,true); f.step();f.step();f.step(); f.key(c,false); for(let i=0;i<30;i++) f.step();}   // long enough for the game to see it let go
  if(byte(f,'mode')!==1||byte(f,'day')!==day||byte(f,'perk')!==perk) throw new Error(`day ${day} did not start`);
  if(process.env.STARTS) return {fares:0,target:0,runs:[],left:[]};   // only checks that each day starts
  const hist=[], held={}; let frames=0;
  const set=(key,v)=>{if(!!held[key]!==v){f.key(key,v);held[key]=v}};
  while(byte(f,'mode')===1&&frames<20000){
    hist.push({L:[line(f,0),line(f,1)],Q:queues(f),F:fronts(f),t:frames,sel:byte(f,'sel')});
    const st=hist[Math.max(0,hist.length-1-s.delay)], p=s.plan(st,s);
    const want={space:false,down:false,left:false,right:false};
    if(day===2&&p.line!==st.sel&&(p.go||s.mash)) want[p.line?'right':'left']=true;
    else{want.space=!!p.go&&frames%6<3}
    for(const kk in want) set(kk,want[kk]);
    f.step(); frames++;
    if(frames%4===0&&byte(f,'drawn')===byte(f,'tick')){   // never more than four sprites on a line
      const o=f.readMemory(sym.oam,128), rows=new Uint8Array(256);
      for(let i=0;i<32&&o[i*4]!==208;i++) for(let y=0;y<16;y++) rows[(o[i*4]+1+y)&255]++;
      if(Math.max(...rows)>4) crowded++;
    }
  }
  const L=[line(f,0),line(f,1)];
  return {fares:word(f,'fares'),target:word(f,'target'),walked:word(f,'walked'),riders:word(f,'riders'),runs:L.map(l=>l.runs),left:L.map(l=>l.cis),late:byte(f,'late')};
}

const players=lines=>({
  'thinks, 0.3 s':{delay:15,plan:send(lines,'thrifty')},
  'thinks, 1 s':{delay:50,plan:send(lines,'thrifty')},
  'thinks, 2 s':{delay:100,plan:send(lines,'thrifty')},
  'only goes full':{delay:15,plan:send(lines,'full')},
  'sends at once':{delay:15,plan:send(lines,'atonce')},
  'mashes the button':{delay:0,mash:true,plan:mash()}});
const days={1:players([0]),2:{...players([0,1]),
  'only the lower line':{delay:15,plan:send([0],'thrifty')},
  'only the upper line':{delay:15,plan:send([1],'thrifty')}}};
// Thinking should always win, whichever improvement they chose. Mashing, or working only one line, should always
// lose, and so should sending at once. Only ever going full is there for information.
const loses=n=>/^(mashes|only the)/.test(n), wins=n=>/^thinks/.test(n);
// Each run: the frames before the day starts, which seeds it, and the improvement: 1 the second spring, 2 the bigger cisterns.
const runs=(k,n)=>k===1?[[200,0],[251,0]]:loses(n)?[[200,1],[251,2]]:[[200,1],[251,1],[200,2],[251,2]];
if(process.env.PART){                          // one day, for the parent run below
  const [key,name,pre,perk]=JSON.parse(process.env.PART);
  const r=play(days[key][name],key,pre,perk);
  console.log(JSON.stringify({r,crowded})); process.exit(0);
}
const wrong=[], won={}; let late=0;
const titles={1:'Day one:',2:'Day two:'};
const keys=process.env.ONLY?process.env.ONLY.split(',').map(Number):[1,2];
const parts=keys.flatMap(k=>Object.keys(days[k]).filter(n=>n.includes(process.env.WHO||'')).flatMap(n=>runs(k,n).map(x=>[k,n,...x]))), got=new Map(); let next=0;
await Promise.all(Array.from({length:+(process.env.JOBS||Math.max(4,Math.min(10,Math.floor(os.cpus().length-os.loadavg()[0]))))},async()=>{
  while(next<parts.length){
    const p=parts[next++];
    got.set(p.join(':'),await new Promise((ok,no)=>execFile(process.execPath,process.argv.slice(1),{env:{...process.env,PART:JSON.stringify(p)}},(e,out)=>e?no(e):ok(JSON.parse(out)))));
  }
}));
for(const key of keys){
  console.log(titles[key]);
  for(const name of Object.keys(days[key]).filter(n=>got.has(`${key}:${n}:200:${key===1?0:1}`))){
    const g=runs(key,name).map(x=>got.get([key,name,...x].join(':'))), r=g.map((x,i)=>({...x.r,perk:['','spring: ','cisterns: '][runs(key,name)[i][1]]})); for(const x of g) crowded+=x.crowded; won[`${key}:${name}`]=r.filter(x=>x.fares>=x.target).length; const w=won[`${key}:${name}`]; if((loses(name)||name==='sends at once')&&w>0||wins(name)&&w<r.length) wrong.push(`day ${key}, ${name}`);
    late=Math.max(late,...r.map(x=>x.late));
    console.log(`${name}: ${won[`${key}:${name}`]} of ${r.length} days won`);
    for(const x of r) console.log(`  ${x.perk}${x.fares} fares of ${x.target} needed; ${x.walked} of ${x.riders} walked; runs ${x.runs.join('+')}; water left ${x.left.join('+')}`);
  }
}
console.log(`${crowded} frames with more than four sprites on a line; at most ${late} late frame(s) in a day`);
if(process.env.ONLY||process.env.WHO){console.log('Part of the check only: no verdict.');process.exit(0)}
if(wrong.length) console.log('Went the wrong way: '+wrong.join('; '));
const bad=crowded||wrong.length;
console.log(bad?'FAILED':'passed');
process.exit(bad?1:0);
