"""Draw Topple's art: dominoes at every angle, a cat, a hand and a room."""
import math
from pathlib import Path
from PIL import Image,ImageDraw
PAL=[(1,0,1),(7,7,7),(7,5,3),(6,4,2),(5,3,1),(4,6,6),(2,4,5),(5,5,6),(0,4,2),(7,1,1),(4,0,1),(7,6,0),(1,6,2),(1,3,7),(7,5,4),(2,2,3)]
BLK,WHT,WL,WM,WD,WALL,WALL2,GREY,DGRN,RED,DRED,YEL,GRN,BLU,SKIN,SLATE=range(16); NONE=16
RGB=[tuple(c*255//7 for c in p) for p in PAL]
Z=8
class Pic:
    """An indexed picture drawn large, then cut down to size by majority vote."""
    def __init__(s,w,h,ox=0,oy=0,fill=NONE): s.w,s.h,s.ox,s.oy=w,h,ox,oy; s.im=Image.new('L',(w*Z,h*Z),fill); s.d=ImageDraw.Draw(s.im)
    def p(s,pts): return [((x+s.ox)*Z,(y+s.oy)*Z) for x,y in pts]
    def poly(s,pts,c): s.d.polygon(s.p(pts),fill=c)
    def oval(s,x,y,rx,ry,c,rot=0):
        pts=[]
        for i in range(48):
            t=i*math.pi/24; a,b=rx*math.cos(t),ry*math.sin(t); r=math.radians(rot); pts.append((x+a*math.cos(r)-b*math.sin(r),y+a*math.sin(r)+b*math.cos(r)))
        s.poly(pts,c)
    def limb(s,pts,w,c):
        q=s.p(pts); s.d.line(q,fill=c,width=int(w*Z),joint='curve')
        for x,y in q: r=w*Z/2; s.d.ellipse((x-r,y-r,x+r,y+r),fill=c)
    def small(s,outline=True):
        src=s.im.load(); g=[[NONE]*s.w for _ in range(s.h)]
        for y in range(s.h):
            for x in range(s.w):
                n={}
                for j in range(Z):
                    for i in range(Z): v=src[x*Z+i,y*Z+j]; n[v]=n.get(v,0)+1
                g[y][x]=max(n,key=lambda k:(n[k],k))
        if outline:
            o=[r[:] for r in g]
            for y in range(s.h):
                for x in range(s.w):
                    if g[y][x]==NONE and any(0<=x+i<s.w and 0<=y+j<s.h and g[y+j][x+i]!=NONE for i,j in((1,0),(-1,0),(0,1),(0,-1))): o[y][x]=BLK
            g=o
        return g
# ---------------------------------------------------------------- dominoes
H,HW,HT=11.5,4.2,1.3; BOX=(16,20); HOT=(8,14)                        # sprite box; where the foot of the domino stands in it
FACES=[((0,0,0),(0,1,0),(0,1,1),(0,0,1),'back'),((1,0,0),(1,1,0),(1,1,1),(1,0,1),'face'),((0,0,0),(1,0,0),(1,0,1),(0,0,1),'side'),((0,1,0),(1,1,0),(1,1,1),(0,1,1),'side'),((0,0,1),(1,0,1),(1,1,1),(0,1,1),'top'),((0,0,0),(1,0,0),(1,1,0),(0,1,0),'side')]
COLOURS=[(RED,DRED),(YEL,WD),(GRN,DGRN),(BLU,SLATE),(WHT,GREY)]
def domino(theta,lean,col):
    if theta%180==0: theta+=13                          # turn an edge-on domino a little, so its colour shows
    th=math.radians(theta); ph=math.radians(lean); c,s=math.cos(th),math.sin(th)
    def P(u,v,h):
        u=(u*2-1)*HT; v=(v*2-1)*HW; h*=H; U=HT+(u-HT)*math.cos(ph)+h*math.sin(ph); V=h*math.cos(ph)-(u-HT)*math.sin(ph)
        return U*c-v*s,(U*s+v*c)*.75-V*.8,(U*s+v*c)*.6+V*.8*.75              # x, y, and how near the eye
    b=[P(u,v,h) for u in(0,1) for v in(0,1) for h in(0,1)]; xs=[q[0] for q in b]; shift=0
    lo,hi=min(xs),max(xs)
    pic=Pic(24,24,12,16)
    fs=sorted(FACES,key=lambda f:sum(P(*q)[2] for q in f[:4]))
    for f in fs:
        k=f[4]; big=k in('face','back'); pic.poly([P(*q)[:2] for q in f[:4]],col[0] if big else (WHT if k=='top' and col[0]!=WHT else col[1]))
    g=pic.small()
    used=[x for x in range(24) if any(g[y][x]!=NONE for y in range(24))]; rows=[y for y in range(24) if any(v!=NONE for v in g[y])]
    x0=used[0]; assert used[-1]-x0<16,(theta,lean,used); y0=rows[0]; assert rows[-1]-y0<20
    x0=max(0,min(x0,used[-1]-15+ (15-(used[-1]-x0))))
    return [r[x0:x0+16]+[NONE]*(16-len(r[x0:x0+16])) for r in (g+[[NONE]*24]*24)[y0:y0+20]],(x0-12,y0-16)
# ---------------------------------------------------------------- the cat: black, with a white bib
FUR,BIB=SLATE,WHT
def face(p,x,y,look=0,eyes='open',tilt=0):
    p.poly([(x-7,y-3),(x-7.5,y-10.5),(x-1.5,y-6)],FUR); p.poly([(x+7,y-3),(x+7.5,y-10.5),(x+1.5,y-6)],FUR); p.poly([(x-6,y-5),(x-6.4,y-8.6),(x-3.4,y-6)],SKIN); p.poly([(x+6,y-5),(x+6.4,y-8.6),(x+3.4,y-6)],SKIN)
    p.oval(x,y,8.4,6.8,FUR); p.oval(x+look*.6,y+3.4,4,2.9,BIB)
    for s in(-1,1):
        ex=x+s*3.6+look*.8
        if eyes=='open': p.oval(ex,y-.9,2.2,2,YEL); p.oval(ex+look*.8,y-.9,.8,1.7,BLK)
        elif eyes=='wide': p.oval(ex,y-1,2.7,2.7,YEL); p.oval(ex,y-1,1.7,1.9,BLK)
        else: p.limb([(ex-1.6,y-.6),(ex,y+.2),(ex+1.6,y-.6)],1,YEL)
    p.oval(x+look,y+1.9,1.1,.8,SKIN)
def cat_walk(i):
    p=Pic(48,40); sw=[(5,-4,-3,4),(1,-1,1,-1),(-4,4,5,-4),(-1,1,-1,1)][i]; b=[0,-1,0,-1][i]
    p.limb([(9,20+b),(4,14+b),(5,7+b),(8,4+b)],3,FUR)
    for k,x in enumerate((12,17,29,33)):
        dx=sw[k]; c=GREY if k%2==0 else FUR; c=FUR; p.limb([(x,24+b),(x+dx*.4,30),(x+dx,35)],4,c); p.limb([(x+dx,35.6),(x+dx+1.4,35.6)],3,BIB)
    p.oval(21,21+b,14,7.2,FUR); p.oval(30,23+b,5,5,BIB); face(p,37,14.5+b,1)
    return p.small()
def cat_run(i):
    p=Pic(48,40); a=[((8,30),(4,33),(40,30),(44,32)),((19,33),(23,34),(27,33),(31,34))][i]
    p.limb([(10,19),(4,15),(1,10)],3,FUR)
    for (x,y),sx in zip(a,(12,14,31,33)): p.limb([(sx,23),(x,y)],4,FUR); p.limb([(x,y+.6),(x+1,y+.6)],3,BIB)
    p.oval(22,21+i,15-2*i,6+i,FUR); p.oval(32,23,4,4,BIB); face(p,38,15+i,1,'wide')
    return p.small()
def cat_sit(look,eyes='open',paw=0):
    p=Pic(48,40); p.limb([(31,34),(38,34),(41,30),(40,26)],3,FUR); p.oval(24,28,9.5,9.5,FUR); p.oval(24,22,7.4,8,FUR); p.oval(24,26,4.4,6.4,BIB)
    if paw==1: p.limb([(28,25),(35,24),(39,22)],4,FUR); p.limb([(39,22),(40.5,21.6)],3.4,BIB)
    elif paw==2: p.limb([(28,26),(37,29),(43,30)],4,FUR); p.limb([(43,30),(44.5,30)],3.4,BIB)
    else: p.limb([(27.6,28),(27.6,35)],3.8,FUR); p.limb([(27.4,36),(28.4,36)],3,BIB)
    p.limb([(20.4,28),(20.4,35)],3.8,FUR); p.limb([(19.6,36),(20.6,36)],3,BIB)
    face(p,24,12.5,look,eyes); return p.small()
def cat_sleep(i):
    p=Pic(48,40); p.oval(24,28.5-i*.5,15,8.5+i*.5,FUR); p.limb([(38,28),(36,35),(26,36.4),(19,35.4)],3.4,FUR); p.limb([(19,35.4),(18,35)],3,BIB); face(p,15,27,0,'shut'); return p.small()
def cat_held():                                          # a cat is as long as it wants to be
    p=Pic(32,64); p.limb([(16,54),(21,58),(20,62)],3,FUR)
    for s in(-1,1): p.limb([(16+s*4,48),(16+s*5,57)],4.4,FUR); p.limb([(16+s*5,57.6),(16+s*5,58.4)],3.6,BIB)
    p.oval(16,36,6.6,17,FUR); p.oval(16,34,3.8,13,BIB)
    for s in(-1,1): p.limb([(16+s*4,21),(16+s*10,19),(16+s*11,23)],3.8,FUR); p.limb([(16+s*11,23.4),(16+s*11,24)],3.4,BIB)
    face(p,16,12.5,0,'open'); return p.small()
CATS=[cat_walk(i) for i in range(4)]+[cat_run(0),cat_run(1),cat_sit(0),cat_sit(1),cat_sit(0,'shut'),cat_sit(1,'open',1),cat_sit(1,'open',2),cat_sleep(0),cat_sleep(1)]
CHOT=(24,36)
# ---------------------------------------------------------------- the hand: its fingertips are where the domino goes
def hand(shut):
    p=Pic(32,24)
    if shut: p.limb([(30,2),(20,9)],7,BLU); p.oval(17,12,6.4,5.6,SKIN); [p.limb([(11+i*3.4,11+i*.6),(10.6+i*3.4,16)],3,SKIN) for i in range(4)]
    else: p.limb([(31,1),(23,6)],7,BLU); p.oval(18,9,6,5,SKIN); p.limb([(14,10),(8,15)],3,SKIN); p.limb([(17,12),(11,18)],3,SKIN); p.limb([(20,13),(16,19)],3,SKIN); p.limb([(13,6),(6,10)],3,SKIN)
    return p.small()
HANDS=[hand(0),hand(1)]; HHOT=(9,18)
def bell(i):
    p=Pic(32,24); 
    p.poly([(5,20),(27,20),(25,17),(7,17)],SLATE); p.oval(16,16,9.4,9.6,YEL); p.poly([(5,17),(27,17),(27,23),(5,23)],NONE); p.poly([(5,20.4),(27,20.4),(26,17),(6,17)],SLATE); p.limb([(12,12),(13.4,10)],1.6,WHT); p.limb([(16,5.6+i*1.4),(16,7)],3,RED)
    if i: [p.limb([(16+a*13,9-b*3),(16+a*15,7-b*6)],1.4,WHT) for a in(-1,1) for b in(0,1)]
    return p.small(outline=True)
BELLS=[bell(0),bell(1)]; BHOT=(16,19)
def arrow():
    p=Pic(16,20); p.poly([(8,17),(2.5,10),(6,10),(6,3),(10,3),(10,10),(13.5,10)],RED); return p.small()
ARROW=arrow()
# ---------------------------------------------------------------- the room
F={'0':"01110 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 01110",'2':"01110 10001 00110 01100 11000 11111",'3':"11110 00001 01110 00001 00001 11110",'4':"00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 10001 01110",'6':"01110 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000",'8':"01110 10001 01110 10001 10001 01110",'9':"01110 10001 01111 00001 00010 01100",
'A':"01110 10001 10001 11111 10001 10001",'B':"11110 10001 11110 10001 10001 11110",'C':"01111 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 11110",'E':"11111 10000 11110 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000",'G':"01111 10000 10111 10001 10001 01111",'H':"10001 10001 11111 10001 10001 10001",'I':"01110 00100 00100 00100 00100 01110",'J':"00001 00001 00001 10001 10001 01110",'K':"10001 10010 11100 10010 10001 10001",'L':"10000 10000 10000 10000 10000 11111",'M':"10001 11011 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001",'O':"01110 10001 10001 10001 10001 01110",'P':"11110 10001 11110 10000 10000 10000",'Q':"01110 10001 10001 10101 10010 01101",'R':"11110 10001 11110 10100 10010 10001",'S':"01111 10000 01110 00001 00001 11110",'T':"11111 00100 00100 00100 00100 00100",'U':"10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 01010 01010 00100",'W':"10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001",'Y':"10001 10001 01010 00100 00100 00100",'Z':"11111 00010 00100 01000 10000 11111",'.':"00000 00000 00000 00000 00000 01100",',':"00000 00000 00000 00100 00100 01000",'!':"00100 00100 00100 00100 00000 00100",'?':"01110 10001 00110 00100 00000 00100","'":"00100 00100 00000 00000 00000 00000",'-':"00000 00000 01110 00000 00000 00000",':':"00000 00100 00000 00000 00100 00000",' ':"00000 "*5+"00000"}
def stamp(g,txt,x,y,c):
    for ch in txt:
        if ch!=' ':
            for j,row in enumerate(F[ch].split()):
                for i,v in enumerate(row):
                    if v=='1': g[y+j][x+i]=c
        x+=6
FLOOR=46
def room():
    import random; R=random.Random(5); g=[[SLATE]*320 for _ in range(200)]
    for y in range(16,FLOOR):
        for x in range(320): g[y][x]=WALL if (x//8)%2 else (WALL if (x*3+y*5)%16 else WALL2)
        if y in(16,): g[y]=[BLK]*320
        if y>=FLOOR-7: g[y]=[WHT if y<FLOOR-2 else GREY if y<FLOOR-1 else BLK]*320
        if y==FLOOR-8: g[y]=[WALL2]*320
    y=FLOOR; n=0
    hs=[7,7,8,8,9,9,10,10,11,11,12,12,13,14,14]
    for h in hs:                                         # boards, wider as they come nearer
        cuts=sorted(R.randrange(8,312) for _ in range(3)); tone=[R.choice((WL,WL,WL,WM)) for _ in range(4)]
        for j in range(h):
            if y>=200: break
            for x in range(320):
                k=sum(x>c for c in cuts); t=tone[k]; g[y][x]=WM if j==h-1 and t==WL else WD if j==h-1 else t
                if x in cuts and j<h-1: g[y][x]=WM if t==WL else WD
            y+=1
        n+=1
    def blob(f,x0,y0,x1,y1):
        for y in range(y0,y1):
            for x in range(x0,x1):
                c=f(x+.5,y+.5)
                if c is not None: g[y][x]=c
    def rug(x,y):
        d=((x-160)/96)**2+((y-126)/40)**2
        if d>1: return None
        return WALL2 if d>.93 else WALL if d>.80 else WALL2 if d>.76 else WALL
    blob(rug,60,80,262,170)
    def box(x0,y0,x1,y1,c,o=BLK):
        for y in range(y0,y1):
            for x in range(x0,x1): g[y][x]=o if y in(y0,y1-1) or x in(x0,x1-1) else c
    box(20,18,52,FLOOR-1,WHT); box(24,21,48,FLOOR-2,GREY); g[33][44]=g[34][44]=g[33][45]=g[34][45]=YEL           # the front door
    box(96,18,132,36,WHT); box(99,20,129,34,BLU); [g.__getitem__(y).__setitem__(114,WHT) for y in range(20,34)]; 
    for x in range(100,128): g[33][x]=GRN; g[32][x]=GRN if (x//3)%2 else g[32][x]
    box(196,19,220,35,WD); box(199,21,217,33,WALL);                                           # somebody's portrait of the cat
    for y,r in enumerate(("1.....1","11...11","1111111","1y111y1","1111111",".11w11.","..111..")):
        for x,v in enumerate(r):
            if v!='.': 
                for i in range(2): g[23+y][201+x*2+i]={'1':SLATE,'y':YEL,'w':WHT}[v]
    return g
ROOM=room()
for t,x,y in (("START",10,74),("FINISH",276,192)): stamp(ROOM,t,x,y,WHT)
for i,c in enumerate("TOPPLE"):                              # a home-made banner
    for y in range(20,33):
        for x in range(138+i*9,147+i*9): ROOM[y][x]=WHT if y<31 or (x-138-i*9)+(y-31)*2 in range(2,7) else ROOM[y][x]
    stamp(ROOM,c,140+i*9,23,(RED,WD,DGRN,BLU,RED,WD)[i])
def basket(g):
    p=Pic(64,32); p.oval(32,17,27,12,WD); p.oval(32,15,22,8.5,DRED); p.oval(32,16,19,6.5,RED); q=p.small()
    for y in range(32):
        for x in range(64):
            if q[y][x]!=NONE: g[y+44][x+250]=q[y][x]
basket(ROOM)
def crate(g):                                              # where the dominoes live
    p=Pic(48,40)
    for i,(c,d) in enumerate(((RED,DRED),(WHT,GREY),(BLU,SLATE),(YEL,WD),(GRN,DGRN))): p.poly([(9+i*6,20),(8+i*6.4,8-(i%2)*3),(13+i*6.4,7-(i%2)*3),(15+i*6,20)],c)
    p.poly([(4,16),(44,16),(41,36),(7,36)],WM); p.poly([(4,16),(44,16),(43.4,20),(4.6,20)],WL); p.poly([(5.4,26),(42.6,26),(42.2,28),(5.8,28)],WD)
    q=p.small()
    for y in range(40):
        for x in range(48):
            if q[y][x]!=NONE: g[y+158][x+6]=q[y][x]
crate(ROOM)
DOM={}
def art():
    if not DOM:
        for c,col in enumerate(COLOURS):
            for a in range(8): DOM[c,'up',a]=domino(a*22.5,0,col)
            for a in range(16):
                for f,l in enumerate((26,52,76)): DOM[c,f,a]=domino(a*22.5,l,col)
    return DOM
def put(g,s,x,y):
    for j,r in enumerate(s):
        for i,v in enumerate(r):
            if v!=NONE and 0<=y+j<200 and 0<=x+i<320: g[y+j][x+i]=v
def save(g,path,k=3):
    im=Image.new('RGB',(320,200)); im.putdata([RGB[v] for r in g for v in r]); im.resize((320*k,200*k),0).save(path)
def planes(g,w):                                          # sprite columns: which pixels, then the four bit planes
    o=bytearray()
    for c in range(0,w,16):
        for r in g:
            b=[0]*5
            for i in range(16):
                v=r[c+i]
                if v!=NONE:
                    b[0]|=0x8000>>i
                    for p in range(4): b[p+1]|=(v>>p&1)<<(15-i)
            for v in b: o+=v.to_bytes(2,'big')
    return bytes(o)
def screen(g):
    o=bytearray()
    for r in g:
        for c in range(0,320,16):
            for p in range(4): o+=sum((r[c+i]>>p&1)<<(15-i) for i in range(16)).to_bytes(2,'big')
    return bytes(o)
flip=lambda g:[r[::-1] for r in g]
def demo():                                               # the run that's already standing on the title screen
    P=[]; x,y=24.,66.; pts=[(24+i*1.0,66) for i in range(0,170)]
    import itertools
    path=[(24+i,66) for i in range(0,200)]+[(224+30*math.sin(math.radians(a)),88.5-22.5*math.cos(math.radians(a))) for a in range(0,181,2)]+[(224-i,111) for i in range(0,130)]+[(94-30*math.sin(math.radians(a)),133.5-22.5*math.cos(math.radians(a))) for a in range(0,181,2)]+[(94+i,156+i*.12) for i in range(0,190)]
    lx,ly=path[0]; pl=[(lx,ly)]
    for px,py in path:
        if math.hypot(px-lx,(py-ly)/.75)>=8: pl.append((px,py)); lx,ly=px,py
    for i,(px,py) in enumerate(pl):
        qx,qy=pl[min(i+1,len(pl)-1)]; rx,ry=pl[max(i-1,0)]
        P.append((round(px),round(py),round(math.degrees(math.atan2((qy-ry)/.75,qx-rx))/22.5)%16))
    return P
def write():
    D=art(); o={}; blob=b''
    def add(n,b):
        nonlocal blob
        if len(blob)&1: blob+=b'\0'
        o[n]=len(blob); blob+=b
    order=[(c,'up',a) for a in range(8) for c in (0,)]
    keys=[(c,)+k for c in range(5) for k in ([('up',a) for a in range(8)]+[(f,a) for f in range(3) for a in range(16)])]
    add('a_dom',b''.join(planes(D[k][0],16) for k in keys)); add('a_domhot',b''.join(bytes([D[k][1][0]&255,D[k][1][1]&255]) for k in keys))
    add('a_cat',b''.join(planes(c,48) for c in CATS)+b''.join(planes(flip(c),48) for c in CATS)); add('a_held',planes(cat_held(),32))
    add('a_hand',b''.join(planes(h,32) for h in HANDS)); add('a_bell',b''.join(planes(h,32) for h in BELLS)); add('a_arrow',planes(ARROW,16))
    add('a_font',b''.join(bytes([int(q,2)<<1 for q in F[chr(c)].split()]+[0,0]) if chr(c) in F else bytes(8) for c in range(32,96)))
    add('a_pal',b''.join((r<<8|g_<<4|b).to_bytes(2,'big') for r,g_,b in PAL))
    add('a_cos',b''.join(round(64*math.cos(i*math.pi/8)).to_bytes(2,'big',signed=True) for i in range(16))); add('a_sin',b''.join(round(64*math.sin(i*math.pi/8)).to_bytes(2,'big',signed=True) for i in range(16)))
    d=demo(); add('a_demo',b''.join(x.to_bytes(2,'big')+y.to_bytes(2,'big')+a.to_bytes(2,'big') for x,y,a in d))
    tune=[]                                                # each domino has a note, so a long run plays a tune
    for bar in range(16):
        ch=[(0,4,7,12),(9,12,16,21),(5,9,12,17),(7,11,14,19)][bar%4]; base=48+(bar//4)*5
        for i in range(8): tune.append(base+[ch[0],ch[1],ch[2],ch[3],ch[2],ch[3],ch[1],ch[2]][i])
    add('a_tune',b''.join(min(4095,round(2000000/16/(440*2**((n-69)/12)))).to_bytes(2,'big') for n in tune))
    add('a_room',screen(ROOM))
    Path('art/art.bin').write_bytes(blob)
    Path('art/art.inc').write_text('; made by draw-art.py\n'+''.join(f'{k} equ art+{v}\n' for k,v in o.items())+f'NDEMO equ {len(d)}\nNLINKS equ {len(tune)}\n')
    print('art',len(blob),'bytes; title run',len(d)); return d
if __name__=='__main__':
    Path('build').mkdir(exist_ok=True)
    write()
    D=art(); g=[r[:] for r in ROOM]; items=[]
    path=[]; x,y=24,66
    def line(x1,y1):
        global x,y
        L=math.hypot(x1-x,(y1-y)/.75); n=int(L//8)
        for i in range(n): path.append((x+(x1-x)*i/n,y+(y1-y)*i/n,math.degrees(math.atan2((y1-y)/.75,x1-x))))
        x,y=x1,y1
    def arc(cx,cy,r,a0,a1):
        global x,y
        n=int(abs(math.radians(a1-a0))*r/8)
        for i in range(n+1): a=math.radians(a0+(a1-a0)*i/n); path.append((cx+r*math.cos(a),cy+r*math.sin(a)*.75,(math.degrees(a)+(90 if a1>a0 else -90))))
        a=math.radians(a1); x,y=cx+r*math.cos(a),cy+r*math.sin(a)*.75
    line(230,66); arc(230,84,24,-90,90); line(60,102); arc(60,123,28,270,90); line(292,144)
    for i,(px,py,an) in enumerate(path):
        c=(i//6)%5; a=round(an/22.5)%16
        fell=i<26; k=(c,min(2,25-i+0) if fell else 'up',a if fell else a%8); s,(dx,dy)=D[k]; items.append((py,s,round(px)+dx,round(py)+dy))
    items.append((96,CATS[0],150-24,96-36)); items.append((182,CATS[10],90-24,182-36)); items.append((186,CATS[6],200-24,186-36)); items.append((66,CATS[11],282-24,70-36))
    items.append((184,BELLS[0],296-16,184-19)); items.append((198,[r for r in cat_held()],20,130)); items.append((199,HANDS[0],292-9,150-18)); items.append((199,HANDS[1],60,120)); items.append((199,ARROW,16,34))
    items.append((150,CATS[4],110-24,166-36)); items.append((150,CATS[5],150-24,166-36)); items.append((187,CATS[9],240-24,180-36))
    for _,s,x,y in sorted(items,key=lambda t:t[0]): put(g,s,x,y)
    stamp(g,"STANDING 058   RECORD 060   TIME 1.12",4,2,WHT); save(g,'build/preview.png'); print(len(path),'dominoes')
