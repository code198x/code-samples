"""Faces, hand, table and lettering for both tables of Oh, Do Have It. The VIC-20's
four-colour characters are 4 fat pixels by 8: background, black and skin are
shared by the whole screen, and each character picks one more of eight colours."""
import os
from PIL import Image
PAL=[(0,0,0),(255,255,255),(150,40,46),(91,214,206),(159,45,173),(65,185,54),(39,36,196),(239,243,71),(159,72,21),(189,136,99),(230,160,160),(170,240,235),(220,150,225),(160,225,150),(150,150,240),(245,245,170)]
BG,K,SK=14,0,10                       # light blue wall, black outline, pink skin
WH,RD,CY,PU,GN,BL,YE=1,2,3,4,5,6,7
class C:
    def __init__(s,w,h,c=BG): s.w,s.h=w,h; s.p=[[c]*w for _ in range(h)]
    def put(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h: s.p[y][x]=c
    def rect(s,x0,y0,x1,y1,c):
        for y in range(y0,y1):
            for x in range(x0,x1): s.put(x,y,c)
    def ell(s,cx,cy,rx,ry,c,line=None):           # rx in fat pixels, ry in lines; an outline one fat pixel thick
        for y in range(s.h):
            for x in range(s.w):
                d=((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2
                if d<=1:
                    e=line is not None and (((abs(x+.5-cx)+1)/rx)**2+((y+.5-cy)/ry)**2>1 or ((x+.5-cx)/rx)**2+((abs(y+.5-cy)+2)/ry)**2>1)
                    s.p[y][x]=line if e else c
    def stamp(s,x,y,rows,m):
        for j,r in enumerate(rows):
            for i,ch in enumerate(r):
                if ch in m: s.put(x+i,y+j,m[ch])
# each head is 7 characters by 9: 28 fat pixels by 72 lines. Eyes and mouths are filled in separately.
def gran():
    c=C(28,72)
    for x,y,rx,ry in ((14,9,5,9),(4,22,5,12),(24,22,5,12),(9,14,7,12),(19,14,7,12),(3,36,4,10),(25,36,4,10)): c.ell(x,y,rx,ry,WH,K)
    for x,y,rx,ry in ((14,9,3,6),(4,22,3,9),(24,22,3,9),(9,14,5,9),(19,14,5,9)): c.ell(x,y,rx,ry,WH)
    c.ell(14,42,12,27,SK,K)
    c.rect(5,12,23,17,WH); c.rect(5,17,23,24,SK)
    for x in range(5,23): c.put(x,16+(x%4<2),K)
    c.rect(13,48,15,52,K); c.rect(13,48,14,50,SK)
    c.rect(0,66,28,72,PU)
    return c
def aunt():
    c=C(28,72)
    c.ell(14,44,11,28,SK,K)
    c.rect(2,13,26,19,K); c.rect(3,14,25,18,GN); c.rect(4,19,24,24,SK)
    c.rect(7,0,21,14,K); c.rect(8,2,20,13,GN); c.rect(8,10,20,12,K)
    c.ell(22,4,3,4,RD,K)
    c.rect(1,19,4,58,K); c.rect(24,19,27,58,K)
    c.rect(13,44,15,54,K); c.rect(13,44,14,52,SK)
    c.rect(0,67,28,72,GN)
    return c
def vicar():
    c=C(28,72)
    c.ell(14,38,13,36,SK,K)
    c.rect(0,30,3,48,K); c.rect(25,30,28,48,K)
    c.ell(14,48,3,6,RD,K)
    c.rect(0,66,28,72,K); c.rect(10,66,18,72,WH)
    return c
# next door: him, the lodger and her
def him():
    c=C(28,72)
    c.ell(14,38,12,34,SK,K)
    for x in (4,7,10,13,16,19,22): c.rect(x,7-abs(x-13)//4*-1,x+3,9-abs(x-13)//4*-1,K)     # what's left of his hair, combed across
    c.rect(0,26,4,46,K); c.rect(24,26,28,46,K)
    c.rect(12,42,16,50,K); c.rect(13,42,15,48,SK)
    c.ell(14,53,9,5,K); c.rect(12,53,16,60,SK)
    c.rect(0,66,28,72,RD)
    return c
def lodger():
    c=C(28,72)
    c.ell(14,46,11,26,SK,K)
    for x,h in ((8,10),(10,5),(12,1),(14,0),(16,3),(18,8)): c.rect(x-1,h,x+2,26,K)
    for x,h in ((8,12),(10,7),(12,3),(14,2),(16,5),(18,10)): c.rect(x,h,x+1,24,PU)
    c.rect(9,16,19,23,PU); c.rect(8,23,20,25,K)
    c.rect(13,46,15,54,K); c.rect(13,46,14,52,SK)
    c.rect(1,42,3,52,K); c.rect(25,42,27,52,K)
    c.rect(0,66,28,72,K); c.rect(2,69,4,71,WH); c.rect(24,69,26,71,WH)
    return c
def her():
    c=C(28,72)
    for x,y,rx,ry in ((14,14,11,14),(5,26,5,13),(23,26,5,13),(3,40,4,12),(25,40,4,12)): c.ell(x,y,rx,ry,YE,K)
    for x,y,rx,ry in ((14,14,9,11),(5,26,3,10),(23,26,3,10)): c.ell(x,y,rx,ry,YE)
    c.ell(14,44,11,26,SK,K)
    c.rect(5,17,23,23,YE); c.rect(6,23,22,25,SK)
    for x in range(5,23): c.put(x,22+(x%5<2),K)
    c.rect(13,48,15,52,K); c.rect(13,48,14,50,SK)
    c.rect(2,52,5,60,K); c.rect(3,53,4,59,WH); c.rect(23,52,26,60,K); c.rect(24,53,25,59,WH)
    c.rect(0,67,28,72,BL)
    return c
# eyes: 2 characters by 3 (a brow row above), the same for both eyes
def eye(look,brow):
    c=C(8,24,SK)
    if brow=='up':                          # a raised brow: high, arched and thick, with bare skin under it
        c.rect(2,0,6,3,K); c.rect(1,2,3,4,K); c.rect(5,2,7,4,K)
    elif brow=='cross':                     # pulled down to a thick, straight line
        c.rect(0,3,8,7,K)
    else: c.rect(1,5,7,7,K)
    if look=='shut':
        c.rect(0,14,8,16,K); c.put(0,13,K); c.put(7,13,K); return c
    c.rect(1,7,7,23,WH); c.rect(1,7,7,8,K); c.rect(1,22,7,24,K); c.rect(0,9,1,21,K); c.rect(7,9,8,21,K)
    x,y={'left':(1,12),'right':(5,12),'down':(3,15),'up':(3,8),'mid':(3,11)}[look]
    c.rect(x,y,x+2,y+6,K)
    return c
LOOKS=['left','right','down','up','shut']
def mouth(k,fg=RD):
    c=C(12,16,SK)
    if k=='shut': c.rect(2,6,10,8,K)
    if k=='open': c.ell(6,7,4,6,RD,K)
    if k=='half': c.rect(2,4,10,11,K); c.rect(3,6,9,9,RD)
    if k=='oh': c.ell(6,7,2.6,7,K)
    return c
MOUTHS=[mouth(k) for k in ('shut','half','open','oh')]
# your hand, pointing up, 3 characters wide; and the vicar's, pointing left
CL=BG                                 # the tablecloth
HAND=C(12,56,CL)
HAND.stamp(0,0,["...KK.......","..KSSK......","..KSSKKK....","..KSSKSSK...","..KSSKSSKKK.","..KSSKSSKSSK","..KSSKSSKSSK","..KSSSSSKSSK","..KSSSSSSSSK","KKKSSSSSSSSK","KSSKSSSSSSSK","KSSSSSSSSSSK","KSSSSSSSSSSK",".KSSSSSSSSSK",".KSSSSSSSSSK","..KSSSSSSSSK","..KSSSSSSSK.","...KSSSSSSK."],{'K':K,'S':SK})
HAND.p=[r for r in HAND.p[:18] for _ in (0,1)]+[[CL]*2+[K]*10,[CL]*2+[K]*10]+[[CL]*2+[K]+[RD]*8+[K] for _ in range(18)]
VH=C(12,16,CL)
VH.stamp(0,0,["....KKKKKKKK","..KKSSSSSSSS","KKSSSSSSSSSS","KSSSKSSSSSSS","KKKKSSSSSSSS",".KSSSSSSSSSS",".KKKKSSSSSSS","..KSSSSSSSSS","..KKKSSSSSSS","...KSSSSSSSS","...KKKKKKKKK"],{'K':K,'S':SK})
VH.p=VH.p[:1]+[r for r in VH.p[1:]]
SLEEVE=C(4,16,CL); SLEEVE.rect(0,0,4,12,K)
PLATE=C(20,24,CL)
PLATE.ell(10,14,10,9,CL,K); PLATE.ell(10,14,8,6,CL,K)
def biscuit(c):
    c.ell(10,10,5.2,9,YE,K)
    for x,y in ((8,5),(11,5),(7,9),(12,10),(9,13),(10,9)): c.put(x,y,K); c.put(x,y+1,K)
PB=C(20,24,CL); PB.p=[r[:] for r in PLATE.p]; biscuit(PB)
CUP=C(8,16,CL); CUP.rect(0,2,6,12,K); CUP.rect(1,3,5,10,BL); CUP.rect(6,4,8,9,K); CUP.rect(6,5,7,8,CL); CUP.rect(0,13,8,15,K)
clash=[]
def cell(c,cx,cy,bg=BG):
    """One character: 8 bytes and its colour. Complains if it needs two colours of its own."""
    px=[[c.p[cy*8+j][cx*4+i] for i in range(4)] for j in range(8)]
    own=sorted({v for r in px for v in r}-{BG,K,SK})
    if len(own)>1: 
        n={o:sum(r.count(o) for r in px) for o in own}; keep=max(own,key=n.get); px=[[keep if v in own else v for v in r] for r in px]; clash.append((c.name if hasattr(c,'name') else '?',cx,cy,own)); own=[keep]
    f=own[0] if own else 1
    return bytes(sum({BG:0,K:1,SK:3}.get(v,2)<<(6-2*i) for i,v in enumerate(r)) for r in px),8|f
FONT={'0':"01110 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 01110",'2':"01110 10001 00110 01100 11000 11111",'3':"11110 00001 01110 00001 00001 11110",'4':"00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 10001 01110",'6':"01110 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000",'8':"01110 10001 01110 10001 10001 01110",'9':"01110 10001 01111 00001 00010 01100",
'A':"01110 10001 10001 11111 10001 10001",'B':"11110 10001 11110 10001 10001 11110",'C':"01111 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 11110",'E':"11111 10000 11110 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000",'G':"01110 10000 10111 10001 10001 01110",'H':"10001 10001 11111 10001 10001 10001",'I':"01110 00100 00100 00100 00100 01110",'J':"00001 00001 00001 10001 10001 01110",'K':"10001 10010 11100 10010 10001 10001",'L':"10000 10000 10000 10000 10000 11111",'M':"10001 11011 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001",'O':"01110 10001 10001 10001 10001 01110",'P':"11110 10001 11110 10000 10000 10000",'Q':"01110 10001 10001 10101 10010 01101",'R':"11110 10001 11110 10100 10010 10001",'S':"01111 10000 01110 00001 00001 11110",'T':"11111 00100 00100 00100 00100 00100",'U':"10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 01010 01010 00100",'W':"10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001",'Y':"10001 10001 01010 00100 00100 00100",'Z':"11111 00010 00100 01000 10000 11111",'.':"00000 00000 00000 00000 00000 00100",',':"00000 00000 00000 00100 00100 01000",'!':"00100 00100 00100 00100 00000 00100",'?':"01110 10001 00110 00100 00000 00100","'":"00100 00100 00000 00000 00000 00000",'-':"00000 00000 01110 00000 00000 00000",' ':"00000 "*5+"00000"}
LET=" ABCDEFGHIJKLMNOPQRSTUVWXYZ.,!?'-0123456789"
font=b''.join(bytes([0]+[int(r,2)<<2 for r in FONT[c].split()]+[0]) for c in LET)
def asm(name,b,n=16): return name+'\n'+''.join(' !byte '+','.join(f'${v:02x}' for v in b[i:i+n])+'\n' for i in range(0,len(b),n))
CUPICON=bytes([0,0,0xf0,0xfc,0xf4,0xfc,0x60,0])     # fine pixels: one cup left in the pot
def build(out_dir,guests,brows,cups):
    eyes=[eye(l,b) for b in brows for l in LOOKS]
    clash.clear(); chars=[]
    def index(b):
        if b not in chars: chars.append(b)
        return chars.index(b)
    BLANK=bytes(8); EDGE=bytes([0x55]+[0]*7)
    index(BLANK)
    maps=[]
    for n,f in guests:
        f.name=n; m=[];k=[]
        for cy in range(9):
            for cx in range(7):
                if cy in (3,4,5) and cx in (1,2,4,5): m.append(None);k.append(9); continue
                if cy in (7,) and cx in (2,3,4) or cy==6 and False: m.append(None);k.append(10);continue
                b,col=cell(f,cx,cy); m.append(index(b)); k.append(col)
        maps.append((n,m,k,f))
    EDGECH=index(EDGE)
    pl=[[],[]]; pc=[]
    for c,o in ((PB,pl[0]),(PLATE,pl[1])):
        for cy in range(3):
            for cx in range(5):
                b,col=cell(c,cx,cy); o.append(index(b));
                if c is PB: pc.append(col)
    vh=[index(cell(VH,x,y)[0]) for y in (0,1) for x in (0,1,2)]+[index(cell(SLEEVE,0,y)[0]) for y in (0,1)]
    cup=[index(cell(CUP,x,y)[0]) for y in (0,1) for x in (0,1)]
    if cups: CUPCH=index(CUPICON)
    print(out_dir,'fixed characters',len(chars),'clashes',clash); assert len(chars)+len(LET)<=192 and len(chars)+len(LET)+48<=256
    # characters: 0.. fixed, then letters, then the ones the program redraws
    F=len(chars); L=F; R=F+len(LET)          # R: 18 eye characters, 9 mouths, 18 hand
    out=f'EDGECH = {EDGECH}\nFONTCH = {L}\nEYECH = {R}\nMOUTHCH = {R+18}\nHANDCH = {R+27}\nNFIXED = {F}\nNLET = {len(LET)}\n'+(f'CUPCH = {CUPCH}\n' if cups else '')
    out+=asm('fixed',b''.join(chars))+asm('letters',font)
    for g,(n,m,k,f) in enumerate(maps):
        t=[]
        for i,v in enumerate(m):
            cy,cx=divmod(i,7)
            if v is None:
                if cy in (3,4,5): v=R+g*6+(cy-3)*2+((cx-1)%3)
                else: v=R+18+g*3+(cx-2)
            t.append(v)
        out+=asm('face'+str(g),bytes(t),7)+asm('facecol'+str(g),bytes(k),7)
    out+=asm('eyes',b''.join(cell(e,x,y)[0] for e in eyes for y in (0,1,2) for x in (0,1)))
    out+=asm('mouths',b''.join(cell(e,x,0)[0] for e in MOUTHS for x in (0,1,2)))
    out+=asm('hand_art',b''.join(cell(HAND,x,y)[0] for x in (0,1,2) for y in range(7)))
    out+=asm('plate',bytes(pl[0]))+asm('noplate',bytes(pl[1]))+asm('platecol',bytes(pc))+asm('vhand_top',bytes(vh[:3]+vh[6:7]))+asm('vhand_low',bytes(vh[3:6]+vh[7:]))+asm('cup',bytes(cup))
    open(out_dir+'/constants.a','w').write(''.join(l+'\n' for l in out.split('\n') if ' = ' in l)); open(out_dir+'/art.a','w').write(''.join(l+'\n' for l in out.split('\n') if ' = ' not in l)); print('all characters',R+27+21,'of 256; art bytes',out.count('$'))

build('art',(('gran',gran()),('aunt',aunt()),('vicar',vicar())),('flat','up'),False)
build('art/next-door',(('him',him()),('lodger',lodger()),('her',her())),('flat','up','cross'),True)
