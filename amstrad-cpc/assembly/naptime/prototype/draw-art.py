"""Pictures for Naptime. Mode 0: 160 fat pixels across, 200 lines, 16 colours. All drawn here, from shapes."""
from pathlib import Path
from PIL import Image
FW=[23,0,6,26,16,15,17,24,9,18,1,11,13,3,25,12]        # the firmware's numbers for the sixteen colours
L=(0,128,255); RGB=[(L[(n//3)%3],L[n//9],L[n%3]) for n in range(27)]
PAL=[RGB[n] for n in FW]
SKY,BLK,RED,WHT,SKN,ORG,PNK,YEL,GRN,LIM,NAV,BLU,GRY,DRD,CRM,OLV=range(16)
class C:
    def __init__(s,w,h,c=0): s.w,s.h=w,h; s.p=[[c]*w for _ in range(h)]
    def put(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h: s.p[y][x]=c
    def rect(s,x0,y0,x1,y1,c):
        for y in range(y0,y1):
            for x in range(x0,x1): s.put(x,y,c)
    def box(s,x0,y0,x1,y1,c,o=BLK): s.rect(x0,y0,x1,y1,o); s.rect(x0+1,y0+2,x1-1,y1-2,c)
    def ell(s,cx,cy,rx,ry,c,o=None,ymax=999,ymin=-1):
        for y in range(s.h):
            if not ymin<=y<ymax: continue
            for x in range(s.w):
                if ((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2<=1:
                    inn=o is None or (((abs(x+.5-cx)+1)/rx)**2+((y+.5-cy)/ry)**2<=1 and ((x+.5-cx)/rx)**2+((abs(y+.5-cy)+2)/ry)**2<=1)
                    s.p[y][x]=c if inn else o
    def line(s,x0,y0,x1,y1,c,w=1,h=2):
        n=int(max(abs(x1-x0),abs(y1-y0)/2)*2)+1
        for i in range(n+1):
            x=x0+(x1-x0)*i/n; y=y0+(y1-y0)*i/n; s.rect(round(x),round(y),round(x)+w,round(y)+h,c)
    def limb(s,pts,r,c=SKN):
        """A chubby tube through the points: outline first, then skin."""
        for rr,col in ((r+1,BLK),(r,c)):
            for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
                n=24
                for i in range(n+1): s.ell(x0+(x1-x0)*i/n,y0+(y1-y0)*i/n,rr,rr*2 if col!=BLK else (rr-1)*2+2,col)
    def stamp(s,o,x,y):
        for j,r in enumerate(o.p):
            for i,v in enumerate(r):
                if v: s.put(x+i,y+j,v)
    def copy(s): n=C(s.w,s.h); n.p=[r[:] for r in s.p]; return n
W=48
# ---------------------------------------------------------------- the head: 64 lines, and the arms that go up beside it
def head():
    c=C(W,64)
    c.ell(9,36,4,8,SKN,BLK); c.ell(39,36,4,8,SKN,BLK)           # ears
    c.ell(24,35,15,29,SKN,BLK)
    c.ell(14,46,3,5,PNK); c.ell(34,46,3,5,PNK)                    # cheeks
    c.ell(24,43,1.6,3,ORG)                                        # nose
    c.limb([(23,8),(26,5),(29,7),(28,11),(25,11)],.6,YEL)           # one curl
    return c
HEAD=head()
def up(side):
    c=HEAD.copy(); s=C(W,64); x=(lambda v:v if side=='L' else W-v)
    s.limb([(x(5),66),(x(3.5),40),(x(4),22)],2.6); 
    s.ell(x(4.5),14,3.6,9,SKN,BLK)
    for i in (-2,0,2): s.ell(x(4.5)+i,7,1.2,4,SKN,BLK)
    s.ell(x(4.5),15,2.6,7,SKN)
    c2=s.copy(); c2.stamp(c,0,0); return c2
TOPS=[HEAD,up('L'),up('R')]
# eyes: 24 fat pixels across, 18 lines, both together
def eyes(k,lid=0):
    c=C(24,18,SKN)
    for x in (6,18):
        if k=='shut': c.line(x-3,9,x-1,11,BLK); c.line(x-1,11,x+1,11,BLK); c.line(x+1,11,x+3,9,BLK); continue
        if k=='cross':
            c.line(x-3,5,x+2,9,BLK) if x==6 else c.line(x-3,9,x+2,5,BLK); c.line(x-3,13,x+2,9,BLK) if x==6 else c.line(x-3,9,x+2,13,BLK); continue
        c.ell(x,9,4,8.5,WHT,BLK); dx,dy={'left':(-1.5,2),'right':(1.5,2),'down':(0,3.5),'up':(0,-3),'front':(0,0)}[k]
        c.ell(x+dx,9+dy,1.7,4,NAV); c.put(int(x+dx),int(7+dy),WHT)
        if lid: c.ell(x,9,4,8.5,SKN,None,ymax=lid); c.rect(x-4,lid,x+4,lid+2,BLK)
    return c
EYES=[eyes('left'),eyes('right'),eyes('down'),eyes('front'),eyes('shut'),eyes('cross'),eyes('left',8),eyes('right',8),eyes('down',8),eyes('front',8)]
def mouth(k):
    c=C(16,14,SKN)
    if k=='smile': c.line(3,3,5,7,BLK); c.line(5,7,10,7,BLK); c.line(10,7,12,3,BLK)
    if k=='oh': c.ell(8,6,2.6,6,DRD,BLK)
    if k=='wobble':
        for i in range(8): c.rect(4+i,5+(2 if i%4<2 else 0),5+i,7+(2 if i%4<2 else 0),BLK)
    if k=='cry': c.ell(8,7,7,7,DRD,BLK); c.ell(8,11,4,3,PNK)
    if k=='laugh': c.ell(8,1,6,12,DRD,BLK,ymin=1); c.rect(2,0,14,2,BLK); c.rect(7,2,9,5,WHT)
    if k=='yawn': c.ell(8,7,4,7,DRD,BLK)
    return c
MOUTHS=[mouth(k) for k in('smile','oh','wobble','cry','laugh','yawn')]
# ---------------------------------------------------------------- the body: 72 lines, down to the ground
def body(arms,lean=0):
    c=C(W,72)
    for s in (0,1):                                             # legs stuck out in front, with big soles
        x=(lambda v:W-v if s else v)
        c.limb([(x(17),52),(x(9-lean*(1 if s else -1)),60)],3.6)
        c.ell(x(6.5-lean*(1 if s else -1)),61,4.4,10,SKN,BLK); c.ell(x(6.5-lean*(1 if s else -1)),62,2,5,PNK)
    c.ell(24,24,12,30,SKN,BLK)
    c.ell(24,52,13.5,19,WHT,BLK,ymin=38); c.rect(12,38,36,40,BLK)
    c.ell(24,46,1.8,3.5,YEL,BLK)
    c.put(24,33,ORG); c.put(24,34,ORG)
    for s in (0,1):
        x=(lambda v:W-v if s else v); a=arms[s]
        if a=='down': c.limb([(x(14),8),(x(8),22),(x(7),34)],2.6); c.ell(x(7),38,3,6,SKN,BLK)
        if a=='up': c.limb([(x(14),10),(x(8),6),(x(5),-2)],2.6)
        if a=='out': c.limb([(x(14),8),(x(6),8)],2.6)
        if a=='mouth': c.limb([(x(13),10),(x(9),18),(x(15),8)],2.6); c.ell(x(17),5,3,6,SKN,BLK)
        if a=='fist': c.limb([(x(14),8),(x(6),14),(x(5),4)],2.6); c.ell(x(5),3,3.2,6,SKN,BLK)
    return c
BODIES=[body(('down','down')),body(('down','down'),1),body(('up','down')),body(('down','up')),body(('out','down')),body(('down','out')),body(('mouth','mouth')),body(('fist','fist'))]
# ---------------------------------------------------------------- asleep: curled up, 64 fat pixels by 64 lines
def asleep():
    c=C(56,64)
    c.ell(37,42,17,22,SKN,BLK); c.ell(42,45,13,18,WHT,BLK); c.ell(33,42,11,19,SKN)
    c.limb([(45,55),(50,57)],3); c.ell(52,54,3.2,9,SKN,BLK); c.ell(52.5,55,1.5,5,PNK)
    c.ell(15,38,14,25,SKN,BLK); c.ell(6,47,3,5,PNK); c.ell(21,49,3,5,PNK); c.ell(14,44,1.6,3,ORG)
    for x in (8,19): c.line(x-3,37,x-1,39,BLK); c.line(x-1,39,x+1,39,BLK); c.line(x+1,39,x+3,37,BLK)
    c.ell(14,52,1.6,3,DRD,BLK)
    c.limb([(13,14),(16,10),(19,12),(17,16)],.6,YEL)
    c.limb([(30,46),(25,55),(20,58)],2.4); c.ell(18,58,2.8,5,SKN,BLK)
    return c
ASLEEP=asleep()
# the arm that comes down over the street: 10 across, 92 lines, hand at the bottom
def slam():
    c=C(12,92); c.ell(6,8,4,8,SKN,BLK); c.rect(2,8,10,70,BLK); c.rect(3,8,9,70,SKN)
    c.ell(6,76,6,14,SKN,BLK)
    for i in (1.8,4.6,7.4,10.2): c.ell(i,86,1.7,6,SKN,BLK)
    c.rect(2,72,10,84,SKN); c.rect(3,66,9,74,SKN); return c
SLAM=slam()
# ---------------------------------------------------------------- the street: 160 by 52, sky showing through as 0
def windows(c,x,y,n,lit=YEL):
    for i in range(n): c.box(x+i*5,y,x+4+i*5,y+9,lit)
def street():
    s=C(160,52)
    def at(x0):                                                 # draw each building at its own place
        def f(o): s.stamp(o,x0,0)
        return f
    b=C(16,52); b.box(0,8,16,52,CRM); b.rect(0,6,16,18,BLK); b.rect(1,8,15,16,RED)          # the post office
    b.rect(5,10,11,14,WHT); b.line(5,10,8,13,BLK,1,1); b.line(8,13,10,10,BLK,1,1)
    windows(b,2,22,1,BLU); windows(b,10,22,1,BLU); b.box(6,34,11,52,NAV); at(4)(b)
    b=C(16,52); b.box(0,14,16,52,ORG); b.rect(0,12,16,16,BLK); b.rect(3,0,13,14,BLK); b.rect(4,2,12,12,YEL); b.ell(8,7,3,4,OLV,BLK)   # the baker's
    for i in range(16): b.rect(i,24,i+1,32,WHT if i%4<2 else RED)
    b.rect(0,32,16,34,BLK); b.box(1,34,9,46,BLU); b.box(10,34,15,52,DRD); at(30)(b)
    b=C(16,52); b.box(0,16,16,52,GRY); b.rect(5,0,11,18,BLK); b.rect(6,2,10,16,WHT); b.rect(7,4,8,10,BLK); b.rect(7,8,9,10,BLK)      # the town hall
    for i in range(4): b.rect(1+i*4,24,3+i*4,48,WHT)
    b.rect(0,20,16,22,BLK); b.rect(0,48,16,50,BLK); b.box(6,34,10,50,NAV); at(56)(b)
    b=C(16,52); b.box(0,20,16,52,BLU); b.rect(0,16,16,22,BLK); b.rect(0,18,16,20,RED); b.rect(6,4,11,18,BLK); b.rect(7,6,10,16,CRM); b.ell(8.5,11,1.2,3.5,YEL)   # the school
    windows(b,1,26,3,CRM); windows(b,1,38,1,CRM); windows(b,11,38,1,CRM); b.box(6,36,10,52,RED); at(82)(b)
    # the park, kept low so the baby shows: a hedge, flowers and a tree at the end
    for x in range(103,160): s.rect(x,46-((x*7)%3),x+1,52,LIM if (x//2)%2 else GRN)
    for x in range(106,150,5): s.ell(x,41+(x%3),1.5,3,(RED,YEL,WHT,PNK)[(x//5)%4]); s.rect(x,44,x+1,48,GRN)
    s.rect(140,26,142,48,BLK); s.box(132,4,150,28,CRM)                     # this way to bed
    for x,y,w,h in ((134,12,5,12),(141,8,7,16)): s.rect(x,y,x+w,y+2,NAV); s.rect(x,y+h-2,x+w,y+h,NAV); s.line(x+w-1,y+1,x,y+h-2,NAV)
    s.rect(155,28,158,50,BLK); s.rect(156,28,157,50,OLV); s.ell(156,18,7,17,GRN,BLK); s.ell(154,13,3,7,LIM)
    # pavement along the gaps
    for x in range(160):
        for y in (50,51):
            if s.p[y][x]==0: s.p[y][x]=GRY
    return s
STREET=street()
def tram(x=0,bell=0):
    c=C(28,22)
    for y in range(22):
        for i in range(28): c.p[y][i]=ROAD[y]
    o=2+x; c.rect(o+2,2,o+22,4,BLK); c.rect(o,4,o+24,17,BLK); c.rect(o+1,5,o+23,16,RED); c.rect(o+1,11,o+23,13,CRM)
    for i in range(5):
        c.rect(o+2+i*4+(i>1)*1,6,o+5+i*4+(i>1)*1,11,WHT if i%2 else YEL)
    c.put(o+3,8,BLK); c.put(o+16,8,BLK); c.put(o+4,9,SKN)
    for i in (5,18): c.ell(o+i,18,2.6,3,GRY,BLK)
    c.rect(o+11,0,o+12,3,BLK)
    return c
ROAD=[GRY,GRY]+[BLK if y in(0,) else GRY for y in range(14)]+[GRY,WHT,BLK]+[GRY]*5; ROAD=(ROAD+[GRY]*28)[:28]
RUBBLE=C(16,52)
for x in range(16): RUBBLE.rect(x,42-((x*5)%7)-(4 if 4<x<12 else 0),x+1,52,(DRD,GRY,ORG,BLK,GRY)[(x*3)%5])
RUBBLE.rect(3,38,6,44,BLK); RUBBLE.rect(10,36,12,44,OLV)

# ---------------------------------------------------------------- patches for the face, cut out of the finished head
def patch(x,y,w,h,f): c=HEAD.copy(); f(c); o=C(w,h); o.p=[r[x:x+w] for r in c.p[y:y+h]]; return o
def put_eyes(e): return lambda c:[c.put(12+i,22+j,v) for j,r in enumerate(e.p) for i,v in enumerate(r) if v!=SKN]
def put_mouth(m): return lambda c:[c.put(16+i,47+j,v) for j,r in enumerate(m.p) for i,v in enumerate(r) if v!=SKN]
EYEP=[patch(12,22,24,18,put_eyes(e)) for e in EYES]; MOUP=[patch(16,47,16,14,put_mouth(m)) for m in MOUTHS]
def put_tram(dy):
    def f(c):
        t=tram(); c.ell(24,52,7,9,DRD,BLK)
        for j,r in enumerate(t.p[:21]):
            for i,v in enumerate(r):
                if 2<=i<26 and not(v==GRY and (j<16 or not 4<=i<=24)): c.put(10+i,40+dy+j,v)
        for x in (13,35): c.ell(x,54+dy,3,6,SKN,BLK)
    return f
MUN=[patch(10,38,28,26,put_tram(d)) for d in (0,3)]+[patch(10,38,28,26,lambda c:None)]
# ---------------------------------------------------------------- out to the machine
def b0(a,b): return sum(((a>>k&1)<<(7-p))|((b>>k&1)<<(6-p)) for k,p in ((0,0),(2,2),(1,4),(3,6)))
def enc(c): return bytes(b0(r[i],r[i+1]) for r in c.p for i in range(0,c.w,2))
assert not any(HEAD.p[0]+HEAD.p[1]+TOPS[1].p[0]+TOPS[2].p[0])
LETTERS=" ABCDEFGHIJKLMNOPQRSTUVWXYZ.,!?'-:0123456789"
F={'0':"01110 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 01110",'2':"01110 10001 00110 01100 11000 11111",'3':"11110 00001 01110 00001 00001 11110",'4':"00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 10001 01110",'6':"01110 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000",'8':"01110 10001 01110 10001 10001 01110",'9':"01110 10001 01111 00001 00010 01100",
'A':"01110 10001 10001 11111 10001 10001",'B':"11110 10001 11110 10001 10001 11110",'C':"01111 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 11110",'E':"11111 10000 11110 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000",'G':"01111 10000 10111 10001 10001 01111",'H':"10001 10001 11111 10001 10001 10001",'I':"01110 00100 00100 00100 00100 01110",'J':"00001 00001 00001 10001 10001 01110",'K':"10001 10010 11100 10010 10001 10001",'L':"10000 10000 10000 10000 10000 11111",'M':"10001 11011 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001",'O':"01110 10001 10001 10001 10001 01110",'P':"11110 10001 11110 10000 10000 10000",'Q':"01110 10001 10001 10101 10010 01101",'R':"11110 10001 11110 10100 10010 10001",'S':"01111 10000 01110 00001 00001 11110",'T':"11111 00100 00100 00100 00100 00100",'U':"10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 01010 01010 00100",'W':"10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001",'Y':"10001 10001 01010 00100 00100 00100",'Z':"11111 00010 00100 01000 10000 11111",'.':"00000 00000 00000 00000 00000 01100",',':"00000 00000 00000 00100 00100 01000",'!':"00100 00100 00100 00100 00000 00100",'?':"01110 10001 00110 00100 00000 00100","'":"00100 00100 00000 00000 00000 00000",'-':"00000 00000 01110 00000 00000 00000",':':"00000 00100 00000 00000 00100 00000",' ':"00000 "*5+"00000"}
font=b''.join(bytes([0]+[(int(q,2)<<2)|(int(q,2)<<1) for q in F[c].split()]+[0]) for c in LETTERS)+bytes([0,254,254,254,254,254,254,0])+bytes([0,254,130,130,130,130,254,0])+bytes([0,60,126,102,102,126,60,0])+bytes([0,0,0,24,24,0,0,0])
rows=b''.join((0xC000+(y//8)*80+(y%8)*2048).to_bytes(2,'little') for y in range(200))
mask=bytes(sum(m for m in (0xAA,0x55) if not v&m) for v in range(256))
parts=[('mask',mask),('rows',rows),('font',font),('roadb',bytes(b0(v,v) for v in ROAD)),('street',enc(STREET)),('rubble',enc(RUBBLE)),('tram0',enc(tram(0))),('tram1',enc(tram(1))),('slamart',enc(SLAM)),('asleepart',enc(ASLEEP)),
 ('tops',b''.join(map(enc,TOPS))),('bodies',b''.join(map(enc,BODIES))),('eyeart',b''.join(map(enc,EYEP))),('mouthart',b''.join(map(enc,MOUP))),('munch',b''.join(map(enc,MUN)))]
def write(d):
    o=' align 256\nart: incbin "art/art.bin"\n'; blob=b''
    for n,b in parts: o+=f'{n} equ art+{len(blob)}\n'; blob+=b
    open(d+'/art.bin','wb').write(blob); open(d+'/art.inc','w').write(o); print('art',len(blob),'bytes')
write("art")
if __name__=='__main__':
    Path('build').mkdir(exist_ok=True)
    def im(c,s=4):
        i=Image.new('RGB',(c.w,c.h)); [i.putpixel((x,y),PAL[c.p[y][x]]) for y in range(c.h) for x in range(c.w)]; return i.resize((c.w*s,c.h*s//2),0)
    def scene(cx,top,bod,eye,mo,tx=None,sl=None,hold=False):
        s=C(160,200); s.stamp(TOPS[top],cx-24,36); s.stamp(BODIES[bod],cx-24,100)
        if hold: t=tram(); t.p=[[0 if v==GRY and (j<2 or j>20) else v for v in r] for j,r in enumerate(t.p)]; 
        e=EYES[eye]; m=MOUTHS[mo]
        for j,r in enumerate(e.p):
            for i,v in enumerate(r):
                if HEAD.p[22+j][12+i]==SKN: s.put(cx-12+i,36+22+j,v)
        for j,r in enumerate(m.p):
            for i,v in enumerate(r):
                if v!=SKN: s.put(cx-8+i,36+47+j,v)
        s.stamp(STREET,0,120)
        for j in range(28):
            for i in range(160): s.p[172+j][i]=ROAD[j]
        if tx is not None:
            t=tram()
            for j,r in enumerate(t.p):
                for i,v in enumerate(r): s.put(tx-14+i,174-2+j,v)
        if sl is not None: s.stamp(SLAM,sl-6,102)
        return s
    S=[scene(48,0,0,1,0,90),scene(76,2,3,1,1,98),scene(62,0,5,1,4,77,77),scene(110,0,7,5,3,30)]
    z=C(160,200); z.stamp(ASLEEP,104,108); z.stamp(STREET,0,120)
    for j in range(28):
        for i in range(160): z.p[172+j][i]=ROAD[j]
    S+=[z,scene(50,0,6,9,5,120)]
    for j in range(26):
        for i in range(28): S[-1].p[36+38+j][50-24+10+i]=MUN[0].p[j][i]
    o=Image.new('RGB',(3*644,2*404)); [o.paste(im(s),(k%3*644,k//3*404)) for k,s in enumerate(S)]; o.save('build/preview.png')
