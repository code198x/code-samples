"""Assemble Wet Cement, then put it on a disk and in a bare start-up ROM."""
import os,struct,subprocess,sys
from pathlib import Path
ASM=os.environ.get('ASM198X','asm198x'); B=Path('build'); B.mkdir(exist_ok=True)
for f in('game.bin','cement.st','cement.rom'): (B/f).unlink(missing_ok=True)
def assemble(src,base):
    exe=B/(Path(src).stem+'.exe'); exe.unlink(missing_ok=True)
    r=subprocess.run([ASM,'--dialect','vasm','--exe',f'--sym={exe.with_suffix(".sym")}',src,'-o',str(exe)],capture_output=True,text=True)
    if r.returncode or not exe.exists(): sys.exit(r.stdout+r.stderr)
    d=exe.read_bytes(); p=0; L=lambda: struct.unpack('>I',d[p:p+4])[0]
    assert L()==0x3f3; p=20; assert struct.unpack('>I',d[8:12])[0]==1; p=24          # one hunk
    assert L()==0x3e9; n=struct.unpack('>I',d[p+4:p+8])[0]*4; code=bytearray(d[p+8:p+8+n]); p+=8+n
    while L()!=0x3f2:
        assert L()==0x3ec,hex(L()); p+=4
        while L():                                          # every address in the program moves to where it will run
            k=L(); p+=8
            for _ in range(k): o=L(); p+=4; v=struct.unpack('>I',code[o:o+4])[0]; code[o:o+4]=struct.pack('>I',v+base)
        p+=4
    return bytes(code)
game=assemble('cement.asm',0x20000); (B/'game.bin').write_bytes(game)
assert len(game)<=0x30000,len(game)
rom=assemble('rom-start.asm',0); assert len(rom)<=0x30000; (B/'cement.rom').write_bytes(rom.ljust(0x30000,b'\xff'))
print('game',len(game),'bytes')

# The disk: 720 KB, double sided. The first sector loads the game, which starts on the second track.
n=-(-len(game)//512); (B/'size.inc').write_text(f'NSECT equ {n}\n')
boot=assemble('disk-start.asm',0); assert len(boot)<=510,len(boot)
boot=bytearray(boot.ljust(512,b'\0')); words=sum(struct.unpack('>255H',boot[:510])); boot[510:]=struct.pack('>H',(0x1234-words)&0xffff)     # what makes a sector bootable
disk=bytearray(737280); disk[:512]=boot
for fat in(512,512*4): disk[fat:fat+3]=b'\xf9\xff\xff'
disk[9*512:9*512+len(game)]=game; (B/'cement.st').write_bytes(disk); print('disk: game in',n,'sectors')
