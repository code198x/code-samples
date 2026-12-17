"""Assemble Naptime, pack it, and put it behind its own start-up code in a 32 KB ROM image."""
import os,subprocess,sys
from pathlib import Path
ASM=os.environ.get('ASM198X','asm198x')
B=Path('build'); B.mkdir(exist_ok=True); [ (B/f).unlink(missing_ok=True) for f in('naptime.bin','naptime.rom','part1.lz','part2.lz')]
def run(*a):
    r=subprocess.run(a,capture_output=True,text=True)
    if r.returncode: print(r.stdout[-2000:],r.stderr[-2500:]); sys.exit(1)
def pack(d):
    out=bytearray(); lit=bytearray(); tab={}; i=0
    def flush():
        while lit: n=min(127,len(lit)); out.append(n); out.extend(lit[:n]); del lit[:n]
    while i<len(d):
        best=0;bo=0
        for j in reversed(tab.get(d[i:i+4],[])[-200:]):
            n=4
            while n<130 and i+n<len(d) and d[j+n]==d[i+n]: n+=1
            if n>best: best,bo=n,i-j
            if n==130: break
        st=1
        if best>=4: flush(); out.append(128+best-3); out+=bo.to_bytes(2,'little'); st=best
        else: lit.append(d[i])
        for k in range(i,i+st): tab.setdefault(d[k:k+4],[]).append(k)
        i+=st
    flush(); out.append(0); return bytes(out)
run(ASM,'--dialect','pasmonext','--cpu','z80','naptime.asm','-o','build/naptime.bin','--sym=build/naptime.sym')
g=(B/'naptime.bin').read_bytes(); print('program and art',len(g),'bytes; limit',0xad40); assert len(g)<=0xad40
lo,hi=1,len(g)                      # split so each half fits its ROM
cut=len(g)*45//100
while True:
    a,b=pack(g[:cut]),pack(g[cut:]); 
    if len(a)>0x3f00-0x80: cut-=800; continue
    break
print('packed',len(a),len(b)); assert len(b)<=0x4000
(B/'part1.lz').write_bytes(a); (B/'part2.lz').write_bytes(b)
run(ASM,'--dialect','pasmonext','--cpu','z80','start.asm','-o','build/naptime.rom'); assert (B/'naptime.rom').stat().st_size==32768
