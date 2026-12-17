"""Draw Wet Cement's art: a town square, and everyone who'd like to walk on it."""
import random
from pathlib import Path
import math
from PIL import Image,ImageDraw
NONE=16; BLK=0
RGB=[]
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
PAL=[(1,0,1),(7,7,7),(3,3,4),(4,4,5),(6,6,5),(6,4,2),(7,5,2),(7,5,4),(4,2,1),(7,1,1),(7,6,1),(1,3,6),(1,4,2),(4,6,7),(7,6,4),(1,1,2)]
BLK,WHT,WET,MID,DRY,SAND2,SAND,SKIN,BRN,RED,YEL,BLU,GRN,SKY,CRM,INK=range(16)
RGB[:]=[tuple(c*255//7 for c in p) for p in PAL]
X0,Y0,W,H=48,68,224,112                                   # the cement
# ---------------------------------------------------------------- people: 32 by 48, standing at (16,45)
LEG=[(-5,4),(-1,1),(5,-4),(1,-1)]; BOB=[0,-1,0,-1]
def legs(p,i,top,c,shoe,w=4):
    a,b=LEG[i]
    for dx,x in((b,17.5),(a,14.5)): p.limb([(x,top),(x+dx*.4,(top+43)/2),(x+dx,42)],w,c); p.limb([(x+dx,43.4),(x+dx+2.4,43.4)],3,shoe)
def hat(p,b,c,k):
    if k==0: p.poly([(10,8+b),(22,8+b),(21,3.4+b),(17,1.8+b),(12,3+b)],c); p.limb([(9,8+b),(24,8+b)],1.8,c)
    elif k==1: p.poly([(10.4,7.4+b),(21.8,7.4+b),(20.6,3.4+b),(16,2.2+b),(11.6,3.6+b)],c); p.limb([(20,7+b),(25.4,7.4+b)],1.8,c); p.oval(16,2.8+b,1.2,1,WHT)
    else: p.oval(15,5.4+b,6.6,4,c); p.oval(9.8,9+b,2.8,5,c)            # white hair
LOOKS=[(YEL,BLU,GRN,SKIN,0),(BLU,BRN,RED,BRN,1),(RED,INK,WHT,SKIN,2),(GRN,SAND,BLU,SAND2,1)]        # top, trousers, hat, skin, kind of hat
def reader(i,up=True,L=0):                                    # somebody with a map, looking at nothing else
    TOP_,LEGS_,HAT,SK,hk=LOOKS[L]; p=Pic(32,48); b=BOB[i]; legs(p,i,31,LEGS_,INK if LEGS_==BRN else BRN)
    p.poly([(11,17+b),(21,17+b),(22,33+b),(10,33+b)],TOP_); p.oval(16,18+b,5,3,TOP_)
    p.oval(16,9.5+b,5.6,6.4,SK); hat(p,b,HAT,hk)
    if up:
        p.limb([(13,21+b),(18,25+b),(22,22+b)],3.4,TOP_); p.poly([(17,7+b),(22,9+b),(26,6.4+b),(30,9+b),(30,24+b),(26,21.4+b),(22,24+b),(17,22+b)],WHT)
        p.limb([(22,9+b),(22,23+b)],1,DRY); p.limb([(26,7+b),(26,21+b)],1,DRY); p.limb([(18,13+b),(21,15+b),(25,12+b),(29,18+b)],1.4,RED); p.limb([(18,19+b),(24,18+b)],1.4,GRN); p.oval(19,23+b,1.8,1.8,SK)
    else:
        p.limb([(13,20+b),(9,26+b),(12,30+b)],3.4,TOP_); p.poly([(6,25+b),(13,27+b),(11,35+b),(4,33+b)],WHT); p.limb([(7,28+b),(10,32+b)],1.2,RED)
        for x in(16.6,20.4): p.oval(x,9.4+b,1.1,1.5,INK)
        p.limb([(17.4,13+b),(19.6,13+b)],1,INK if SK!=BRN else BLK)
    return p.small()
def oh(L=0):
    TOP_,LEGS_,HAT,SK,hk=LOOKS[L]; p=Pic(32,48); b=-1; legs(p,1,31,LEGS_,INK if LEGS_==BRN else BRN); p.poly([(11,17),(21,17),(22,33),(10,33)],TOP_); p.oval(16,18,5,3,TOP_)
    p.oval(16,9.5,5.8,6.6,SK); hat(p,-2,HAT,hk)
    for x in(13.6,18.4): p.oval(x,9.2,1.7,1.9,WHT); p.oval(x,9.4,1,1.3,BLK)
    p.oval(16,13.6,1.2,1.5,BLK)
    for s in(-1,1): p.limb([(16+s*5,20),(16+s*10,17),(16+s*11,11)],3.4,TOP_); p.oval(16+s*11,9.4,2,2,SK)
    p.poly([(2,30),(9,33),(7,42),(0,39)],WHT); p.limb([(3,34),(6,38)],1.2,RED); return p.small()
def mayor(i,pose='walk'):
    p=Pic(32,48); b=BOB[i] if pose=='walk' else 0; legs(p,i,36,INK,INK,3.6)
    p.poly([(11,17+b),(21,17+b),(25,39+b),(7,39+b)],RED); p.poly([(7.4,36.6+b),(24.6,36.6+b),(25,40+b),(7,40+b)],WHT); p.limb([(16.6,20+b),(16.6,36+b)],2.4,WHT)
    p.limb([(11.4,18+b),(14,25+b),(16.4,26.4+b),(19,25+b),(21,18+b)],1.7,YEL); p.oval(16.4,28+b,2.3,2.3,YEL)
    p.oval(16,10.5+b,6,6,SKIN); p.oval(21.4,11.4+b,1.5,1.3,SKIN); p.oval(17.6,14+b,4.2,1.6,WHT)
    for x in(16.6,20): p.oval(x,9.6+b,1,1.4,INK)
    hat=-5 if pose=='cheer' else 0
    if pose=='cheer': p.limb([(21,20),(26,14),(25,7)],4,RED); p.limb([(11,20),(6,25),(8,30)],4,RED); p.oval(16,6,5,2,DRY); p.poly([(19,5),(29,5),(27.4,-1),(21,-1)],INK); p.limb([(17.6,5.4),(30,5.4)],1.8,INK)
    else:
        p.poly([(11,7+b),(21,7+b),(20.6,1+b),(11.4,1+b)],INK); p.limb([(8,7+b),(24,7+b)],2,INK); p.limb([(11.4,5+b),(20.6,5+b)],1.4,YEL)
        if pose=='stuck': [p.limb([(16+s*5,20),(16+s*12,18),(16+s*12.4,10)],4,RED) for s in(-1,1)]
        else: p.limb([(12,21+b),(11,29+b),(15,32+b)],4,RED)
    return p.small()
def child(i,ball=False):                                  # 32 by 32, standing at (16,29)
    p=Pic(32,32); b=BOB[i]; a,c=[(-6,5),(-1,2),(5,-5),(2,-1)][i]
    for dx,x in((c,17),(a,15)): p.limb([(x,21+b),(x+dx*.5,24.5),(x+dx,27)],3.2,SKIN); p.limb([(x+dx,28),(x+dx+1.6,28)],2.8,RED)
    p.poly([(12,13+b),(20,13+b),(21,23+b),(11,23+b)],GRN); p.limb([(11,19+b),(21,19+b)],1.6,WHT)
    p.oval(16,8+b,5.8,5.6,SKIN); p.poly([(10,8+b),(10.4,3.4+b),(15,.8+b),(20.6,2.2+b),(21.6,5+b),(13,6+b)],BRN); p.limb([(10.4,6+b),(7,4+b)],2.6,BRN)
    for x in(16.4,19.8): p.oval(x,8.2+b,.9,1.3,INK)
    p.limb([(17,11+b),(19.4,10.8+b)],1.1,RED)
    if ball: p.limb([(13,15+b),(19,18+b),(23,16+b)],2.8,SKIN); ballat(p,24.6,14+b)
    else: p.limb([(14,15+b),(21,15+b),(25.4,12+b)],2.8,SKIN)
    return p.small()
def ballat(p,x,y,t=0):
    p.oval(x,y,5,5,RED); p.oval(x,y,5,1.7,WHT,20+t); p.oval(x-1.6,y-2.2,1.1,1.1,WHT)
def ball(t): p=Pic(16,16); ballat(p,8,8,t); return p.small()
def dog(i):                                               # 32 by 32, standing at (16,29). 0-1 run, 2-3 sit and wag, 4 play
    p=Pic(32,32)
    def head(x,y,tongue=True):
        p.oval(x,y,5.4,4.8,WHT); p.oval(x+4.4,y+1.6,3.6,2.5,WHT); p.oval(x+7.6,y+.8,1.2,1.1,INK); p.oval(x-2.4,y-.4,2.8,5.2,BRN,18); p.oval(x+1.8,y-1.4,1,1.4,INK)
        if tongue: p.poly([(x+4,y+3.2),(x+6.4,y+3.2),(x+5.8,y+6.6),(x+4.4,y+6.4)],RED)
    if i<2:
        a=[((4,24),(8,27),(24,27),(29,24)),((13,27),(15,28),(19,28),(21,27))][i]
        p.limb([(7,17),(2,12)],2.4,WHT)
        for (x,y),s in zip(a,(9,10,21,22)): p.limb([(s,19),(x,y)],2.8,WHT)
        p.oval(15,18-i,9.4,4.6,WHT); p.oval(12,16.4-i,4,2.8,BRN); head(22,11-i)
    elif i<4:
        p.limb([(8,25),(3,23),(2,18) if i==2 else (5,17)],2.6,WHT); p.oval(12,23,6,5.6,WHT); p.poly([(10,18),(17,11),(21,15),(19,27),(12,27)],WHT); p.oval(11,21,3,2.6,BRN); p.limb([(18,19),(18,27.4)],2.8,WHT); p.limb([(13,27.6),(16,27.6)],2.6,WHT); head(19,9.5)
    else:
        p.limb([(6,13),(3,6)],2.6,WHT); p.oval(9,16,5.4,5,WHT); p.poly([(8,12),(22,18),(22,24),(8,21)],WHT); p.oval(10,14.4,3,2.4,BRN)
        for x in(6,9): p.limb([(x,18),(x,27)],2.8,WHT)
        p.limb([(18,23),(26,27.4)],2.8,WHT); head(21,18)
    return p.small()
def pigeon(i):                                            # 16 by 16, standing at (8,14). 0-1 walk, 2 peck, 3-4 fly
    p=Pic(16,16)
    if i<3:
        for x,d in((7,1-i*2),(9,i*2-1)): p.limb([(x,10),(x+(d if i<2 else 0),13.2)],1.1,RED)
        p.oval(7,8.4,4.8,3.2,MID,-12); p.poly([(1,8),(4,6.6),(5,10)],WET); p.limb([(5,8.6),(8,9)],1.2,WET)
        hx,hy=[(11.4,4.4),(12.4,4.8),(13,10.4)][i]; p.limb([(9.6,7.4),(hx-.4,hy+1)],3,GRN); p.oval(hx,hy,2,1.9,MID); p.limb([(hx+1.6,hy+.4),(hx+2.4,hy+.6)],1,YEL); p.oval(hx+.3,hy-.2,.7,.7,RED)
    else:
        p.oval(8,9,4.4,2.6,MID,-8); p.oval(12.4,7.4,1.9,1.8,MID); p.limb([(14,7.8),(14.8,8)],1,YEL)
        if i==3: p.poly([(6,8.6),(10,8),(6.6,1),(2,2.4)],WHT)
        else: p.poly([(5.4,9),(10,9),(6,14.6),(2.4,13.6)],WHT)
        p.poly([(1,9),(4,8),(4.6,10.4)],WET)
    return p.small()
# ---------------------------------------------------------------- your hand, with a trowel: the blade's middle is at (11,17)
def hand(k):
    p=Pic(32,32)
    if k==2:                                              # shoo!
        p.limb([(30,9),(22,14)],6,RED); p.oval(17.4,15.6,5,4.4,SKIN)
        for a in range(4): t=math.radians(150+a*24); p.limb([(15+a*.6,14+a*1.3),(17+10*math.cos(t),16-10*math.sin(t)*-1*.9)],2.6,SKIN)
        p.limb([(19,12),(17,6.6)],2.8,SKIN)
        for q in([(5,6),(2,4)],[(10,3),(9,0)],[(3,13),(0,13)]): p.limb(q,1.4,YEL)
    else:
        y=0 if k else -3
        p.poly([(2,15+y),(15,12+y),(21,18+y),(8,22+y)],WHT); p.poly([(8,22+y),(21,18+y),(21,19.6+y),(8,23.6+y)],MID); p.limb([(12,17+y),(16,11+y)],1.8,MID); p.limb([(14,11+y),(22,9+y)],3,BRN)
        p.limb([(31,2+y),(23,7+y)],6,RED); p.oval(19,8.6+y,4.4,3.8,SKIN); [p.limb([(15.6+q*2.3,8+y),(15.4+q*2.3,12+y)],2.4,SKIN) for q in range(3)]
    return p.small()
HHOT=(11,17)
def sign():
    p=Pic(48,40); p.limb([(12,20),(9,36)],2.6,BRN); p.limb([(36,20),(39,36)],2.6,BRN); p.poly([(3,4),(45,4),(45,24),(3,24)],YEL); g=p.small()
    for t,x,y in(("WET",15,7),("CEMENT",6,15)): stamp(g,t,x,y,INK)
    return g
F={'0':"01110 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 01110",'2':"01110 10001 00110 01100 11000 11111",'3':"11110 00001 01110 00001 00001 11110",'4':"00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 10001 01110",'6':"01110 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000",'8':"01110 10001 01110 10001 10001 01110",'9':"01110 10001 01111 00001 00010 01100",
'A':"01110 10001 10001 11111 10001 10001",'B':"11110 10001 11110 10001 10001 11110",'C':"01111 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 11110",'E':"11111 10000 11110 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000",'G':"01111 10000 10111 10001 10001 01111",'H':"10001 10001 11111 10001 10001 10001",'I':"01110 00100 00100 00100 00100 01110",'J':"00001 00001 00001 10001 10001 01110",'K':"10001 10010 11100 10010 10001 10001",'L':"10000 10000 10000 10000 10000 11111",'M':"10001 11011 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001",'O':"01110 10001 10001 10001 10001 01110",'P':"11110 10001 11110 10000 10000 10000",'Q':"01110 10001 10001 10101 10010 01101",'R':"11110 10001 11110 10100 10010 10001",'S':"01111 10000 01110 00001 00001 11110",'T':"11111 00100 00100 00100 00100 00100",'U':"10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 01010 01010 00100",'W':"10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001",'Y':"10001 10001 01010 00100 00100 00100",'Z':"11111 00010 00100 01000 10000 11111",'.':"00000 00000 00000 00000 00000 01100",',':"00000 00000 00000 00100 00100 01000",'!':"00100 00100 00100 00100 00000 00100",'?':"01110 10001 00110 00100 00000 00100","'":"00100 00100 00000 00000 00000 00000",'-':"00000 00000 01110 00000 00000 00000",':':"00000 00100 00000 00000 00100 00000",' ':"00000 "*5+"00000"}
F['%']='11001 11010 00100 01011 10011 00000'
def stamp(g,txt,x,y,c):
    for ch in txt:
        if ch!=' ':
            for j,row in enumerate(F[ch].split()):
                for i,v in enumerate(row):
                    if v=='1': g[y+j][x+i]=c
        x+=6
# ---------------------------------------------------------------- the square
TOPY=52
def square():
    R=random.Random(8); g=[[INK]*320 for _ in range(200)]
    for y in range(16,TOPY):
        for x in range(320): g[y][x]=SKY
    def box(x0,y0,x1,y1,c,o=None):
        for y in range(y0,y1):
            for x in range(x0,x1): g[y][x]=o if o is not None and(y in(y0,y1-1) or x in(x0,x1-1)) else c
    shops=[(0,58,17,CRM,RED,'CAFE'),(58,112,20,SAND,GRN,'BOOKS'),(112,208,16,DRY,None,''),(208,262,21,CRM,BLU,'FISH'),(262,320,17,SAND,RED,'CAKES')]
    for x0,x1,top,c,aw,name in shops:
        box(x0,top,x1,TOPY,c,BLK)
        if aw is None: continue
        for x in range(x0+6,x1-8,14): box(x,top+3,x+7,top+10,SKY if x%3 else WHT,INK)
        for x in range(x0+3,x1-3):
            for y in range(31,38+(1 if (x-x0-3)%8 in(2,3,4,5) else 0)): g[y][x]=aw if ((x-x0-3)//8)%2==0 else WHT
            g[30][x]=BLK
        box(x0+5,39,x1-18,TOPY-3,SKY,INK); box(x1-15,39,x1-5,TOPY,BRN,INK); g[46][x1-8]=YEL
    # the town hall, with pillars and a clock
    for i in range(6): x=118+i*15; box(x,31,x+6,TOPY-2,WHT,MID)
    box(153,36,167,TOPY,BRN,INK); box(114,27,206,31,WHT,MID); box(112,TOPY-3,208,TOPY,WHT,MID)
    for y in range(17,27):
        for x in range(160-(y-14)*4,160+(y-14)*4):
            if 113<=x<207: g[y][x]=WHT if y<26 and abs(x-160)<(y-14)*4-2 else MID
    for y in range(17,29):
        for x in range(150,170):
            d=math.hypot(x+.5-160,(y+.5-23))
            if d<6: g[y][x]=WHT if d<4.8 else INK
    for x,y in((160,23),(160,22),(160,21),(160,20),(161,24),(162,24)): g[y][x]=INK
    for y in range(TOPY,200):                             # paving
        r=(y-TOPY); row=int(r//10); off=(row%2)*12
        for x in range(320):
            k=(x+off)//24; e=(x+off)%24==0 or r%10==0; g[y][x]=SAND2 if e or (k*7+row*5)%9==0 else SAND
    for x in range(320): g[TOPY][x]=BRN
    for y in range(Y0-5,Y0+H+5):                          # planks round the cement
        for x in range(X0-6,X0+W+6):
            if not(Y0<=y<Y0+H and X0<=x<X0+W): g[y][x]=BLK if y in(Y0-5,Y0+H+4,Y0-1,Y0+H) or x in(X0-6,X0+W+5,X0-1,X0+W) else BRN if (x*3+y)%17<2 else SAND2
            else: g[y][x]=WET
    return g
ROOM=square()
put(ROOM,sign(),0,110)                                     # it doesn't help
# ---------------------------------------------------------------- marks: pressed-in shapes, dark inside with a light lower edge
P=lambda s:s.split()
MARKS=dict(shoe=P(".####.## #####.## .####.##"),small=P("###.# ###.#"),bird=P("..#. ##.. ..#."),paw=P("#.#. .... ###. ###."),ball=P("..####.. .######. .######. ..####.."))
def mark(rows):                                            # 8 rows: dark words, then light words
    g=[[0]*16 for _ in range(8)]
    for y,r in enumerate(rows):
        for x,v in enumerate(r): g[y+1][x+1]=1 if v=='#' else 0
    li=[[1 if not g[y][x] and ((y and g[y-1][x]) or (x and y and g[y-1][x-1])) else 0 for x in range(16)] for y in range(8)]
    w=lambda m:b''.join(sum(v<<(15-i) for i,v in enumerate(r)).to_bytes(2,'big') for r in m); return w(g)+w(li)
MK=['shoe','small','bird','paw','ball']
PEOPLE=[[reader(i,True,L) for i in range(4)]+[reader(i,False,L) for i in range(4)]+[oh(L)] for L in range(4)]; READ=PEOPLE[0]
MAY=[mayor(i) for i in range(4)]+[mayor(1,'cheer'),mayor(1,'stuck')]
KID=[child(i) for i in range(4)]+[child(i,True) for i in range(4)]
DOG=[dog(i) for i in range(5)]; PIG=[pigeon(i) for i in range(5)]; BALL=[ball(0),ball(50),ball(100)]; HANDS=[hand(i) for i in range(3)]
def write():
    o={}; blob=b''
    def add(n,b):
        nonlocal blob
        if len(blob)&1: blob+=b'\0'
        o[n]=len(blob); blob+=b
    both=lambda L,w:b''.join(planes(c,w) for c in L)+b''.join(planes(flip(c),w) for c in L)
    add('a_read',b''.join(both(R,32) for R in PEOPLE)); add('a_mayor',both(MAY,32)); add('a_kid',both(KID,32)); add('a_dog',both(DOG,32)); add('a_pig',both(PIG,16)); add('a_ball',both(BALL,16)); add('a_hand',b''.join(planes(h,32) for h in HANDS))
    add('a_marks',b''.join(mark(MARKS[k]) for k in MK))
    add('a_font',b''.join(bytes([int(q,2)<<1 for q in F[chr(c)].split()]+[0,0]) if chr(c) in F else bytes(8) for c in range(32,96)))
    add('a_pal',b''.join((r<<8|g_<<4|b).to_bytes(2,'big') for r,g_,b in PAL))
    w4=lambda f:b''.join((sum((f(i)>>p&1)<<(15-i) for i in range(16))).to_bytes(2,'big') for p in range(4))
    st=b''                                                  # drying, in five stages: even rows, odd rows, then the colours of a mark's dark and light parts
    for A,B,D,L in((WET,WET,INK,DRY),(WET,MID,INK,DRY),(MID,MID,INK,WHT),(MID,DRY,INK,WHT),(DRY,DRY,WET,WHT)): st+=w4(lambda i:(A,B)[i&1])+w4(lambda i:(B,A)[i&1])+w4(lambda i:D)+w4(lambda i:L)
    add('a_stage',st)
    R=random.Random(3); first=b''                          # how many seconds each patch takes to set: the edges go first
    for r in range(14):
        for c in range(14): e=min(c,13-c,r,13-r); first+=bytes([max(30,min(96,44+e*7+R.randrange(-7,8)))])
    add('a_first',first); add('a_room',screen(ROOM)); Path('art/art.bin').write_bytes(blob)
    Path('art/art.inc').write_text('; made by draw-art.py\n'+''.join(f'{k} equ art+{v}\n' for k,v in o.items())); print('art',len(blob),'bytes')
if __name__=='__main__': write()
