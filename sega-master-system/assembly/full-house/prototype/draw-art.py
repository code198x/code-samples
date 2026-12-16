"""Draw Full House's prototype art and convert it to Master System tiles and maps."""
import random
from pathlib import Path
from PIL import Image, ImageDraw
HERE=Path(__file__).parent
OUT=HERE/'art'          # what the assembler includes
LOOK=HERE/'build'       # pictures for people
OUT.mkdir(exist_ok=True); LOOK.mkdir(exist_ok=True)
W,H=256,192
def c(r,g,b): return r|g<<2|b<<4
def rgb(v): return tuple((v>>s&3)*85 for s in (0,2,4))
#        sky       black    white    skin     red      dkred    green    dkgreen  stone    stonedk  brown    tan      yellow   blue     pink     pale
LIT=[c(1,2,3),c(0,0,0),c(3,3,3),c(3,2,2),c(3,0,0),c(2,0,0),c(1,2,0),c(0,1,0),c(2,2,2),c(1,1,1),c(2,1,0),c(3,2,1),c(3,3,1),c(0,1,3),c(3,1,2),c(2,2,3)]
DIM=[c(0,0,1),c(0,0,0),c(1,1,2),c(1,1,1),c(1,0,0),c(1,0,0),c(0,1,1),c(0,0,0),c(1,1,1),c(0,0,0),c(1,0,0),c(1,0,1),c(2,2,0),c(0,0,2),c(1,0,1),c(1,1,2)]
SKY,K,WH,SK,R,DR,G,DG,ST,SD,B,T,Y,U,M,P=range(16)
KEY=dict(zip('.KWSRrGgLDBTYUMP',range(16)))
rnd=random.Random(7)

# ---------------------------------------------------------------- font
GL={
'A':"01110 10001 10001 11111 10001 10001 10001",'B':"11110 10001 11110 10001 10001 10001 11110",
'C':"01111 10000 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 10001 11110",
'E':"11111 10000 11110 10000 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000 10000",
'G':"01111 10000 10000 10011 10001 10001 01111",'H':"10001 10001 11111 10001 10001 10001 10001",
'I':"01110 00100 00100 00100 00100 00100 01110",'J':"00111 00001 00001 00001 10001 10001 01110",
'K':"10001 10010 11100 10010 10001 10001 10001",'L':"10000 10000 10000 10000 10000 10000 11111",
'M':"10001 11011 10101 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001 10001",
'O':"01110 10001 10001 10001 10001 10001 01110",'P':"11110 10001 10001 11110 10000 10000 10000",
'Q':"01110 10001 10001 10001 10101 10010 01101",'R':"11110 10001 10001 11110 10010 10001 10001",
'S':"01111 10000 01110 00001 00001 10001 01110",'T':"11111 00100 00100 00100 00100 00100 00100",
'U':"10001 10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 10001 01010 01010 00100",
'W':"10001 10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001 10001",
'Y':"10001 10001 01010 00100 00100 00100 00100",'Z':"11111 00010 00100 00100 01000 10000 11111",
'0':"01110 10011 10011 10101 11001 11001 01110",'1':"00100 01100 00100 00100 00100 00100 01110",
'2':"01110 10001 00001 00110 01000 10000 11111",'3':"11110 00001 00001 01110 00001 00001 11110",
'4':"00010 00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 00001 10001 01110",
'6':"01110 10000 11110 10001 10001 10001 01110",'7':"11111 00001 00010 00100 00100 01000 01000",
'8':"01110 10001 01110 10001 10001 10001 01110",'9':"01110 10001 10001 10001 01111 00001 01110",
'.':"00000 00000 00000 00000 00000 00110 00110",',':"00000 00000 00000 00000 00110 00110 00100",
'!':"00100 00100 00100 00100 00100 00000 00100",'?':"01110 10001 00001 00110 00100 00000 00100",
"'":"00100 00100 01000 00000 00000 00000 00000",'-':"00000 00000 00000 01110 00000 00000 00000",
':':"00000 00110 00110 00000 00110 00110 00000",'(':"00010 00100 01000 01000 01000 00100 00010",
')':"01000 00100 00010 00010 00010 00100 01000",'*':"00100 10101 01110 11111 01110 10101 00100"}
def glyph(im,ch,x,y,col,s=1):
    if ch not in GL: return
    for j,row in enumerate(GL[ch].split()):
        for i,b in enumerate(row):
            if b=='1':
                for a in range(s):
                    for d in range(s): im.putpixel((x+i*s+a,y+j*s+d),col)
def new(w,h,col=0): return Image.new('L',(w,h),col)

# ---------------------------------------------------------------- scenery
CAST=(1,6,9,11)      # wall rectangle: col,row,w,h
def castle(lean):
    """A painted flat, 46x84, obviously canvas: battlements, a door, a few bricks."""
    f=new(50,84); d=ImageDraw.Draw(f)
    d.rectangle((1,9,46,83),fill=ST)
    for x in (1,14,27,40): d.rectangle((x,0,x+(6 if x==40 else 7),10),fill=ST)
    for (x,y,w) in ((6,16,8),(30,14,9),(17,24,8),(5,34,7),(35,36,8),(6,56,6),(37,60,7),(33,24,6),(5,72,6),(38,76,6)):
        d.line((x,y,x+w,y),fill=SD); d.line((x+w,y,x+w,y+4),fill=SD)
    d.rectangle((20,14,27,22),fill=SD); d.line((23,14,23,22),fill=K)      # slit window
    d.ellipse((13,44,34,66),fill=K); d.rectangle((13,55,34,83),fill=K)
    d.ellipse((15,46,32,64),fill=B); d.rectangle((15,55,32,83),fill=B)
    for x in (20,26): d.line((x,48,x,83),fill=K)
    d.rectangle((29,66,30,68),fill=Y)
    # outline
    o=f.copy()
    for y in range(84):
        for x in range(50):
            if f.getpixel((x,y))==0 and any(0<=x+a<50 and 0<=y+e<84 and f.getpixel((x+a,y+e)) for a,e in((1,0),(-1,0),(0,1),(0,-1))): o.putpixel((x,y),K)
    g=new(72,88)
    for y in range(84):
        s=round(lean*(1-y/84)**1.0)
        for x in range(50):
            v=o.getpixel((x,y))
            if v: g.putpixel((x+2+s,y+4),v)
    return g
def fallen():
    g=new(72,88); d=ImageDraw.Draw(g)
    d.rectangle((0,74,62,83),fill=K); d.rectangle((1,75,61,82),fill=ST)
    for y in (74,79): d.rectangle((62,y,68,y+3),fill=K); d.rectangle((62,y+1,67,y+2),fill=ST)
    d.rectangle((1,77,26,81),fill=B); d.line((1,79,26,79),fill=K)
    for x in (34,44,55): d.line((x,75,x,82),fill=SD)
    return g
def cloud(im,x,y,w):
    d=ImageDraw.Draw(im)
    for a in (w//4,3*w//4): d.line((x+a,16,x+a,y+6),fill=K)
    def blobs(g,col):
        d.ellipse((x+g,y+8+g,x+16-g,y+23-g),fill=col); d.ellipse((x+8+g,y+g,x+w-14-g,y+22-g),fill=col)
        d.ellipse((x+w-20+g,y+6+g,x+w-1-g,y+23-g),fill=col); d.rectangle((x+8,y+12+g,x+w-9,y+23-g),fill=col)
    blobs(0,K); blobs(1,WH)
    for a,b,e in ((6,19,14),(20,17,30)): d.line((x+a,y+b,x+e,y+b),fill=ST)
def bush(im):
    d=ImageDraw.Draw(im); x,y=104,110
    L=[(0,8,17,26),(9,1,27,24),(20,4,34,26),(27,7,39,26)]
    for g,col in ((0,K),(1,G)):
        for a,b,e,f in L: d.ellipse((x+a+g,y+b+g,x+e-g,y+f-g),fill=col)
        d.rectangle((x+1+g,y+16,x+38-g,y+25-g),fill=col)
    for a,b in ((5,15),(14,8),(22,12),(31,13),(11,18),(27,19),(18,20),(35,18)): d.arc((x+a-3,y+b-3,x+a+3,y+b+3),200,340,fill=DG)
    for a,b in ((9,14),(24,9),(31,20),(15,22)): d.rectangle((x+a,y+b,x+a+1,y+b+1),fill=R)
def tree(im):
    d=ImageDraw.Draw(im)
    d.rectangle((200,68,224,130),fill=K); d.rectangle((201,68,223,129),fill=B)
    d.polygon([(200,130),(194,135),(230,135),(224,130)],fill=K); d.polygon([(201,129),(197,134),(227,134),(223,129)],fill=B)
    for x,a,b in ((206,80,104),(213,90,122),(218,76,96),(209,112,126)): d.line((x,a,x,b),fill=K)
    d.ellipse((209,98,217,107),fill=K); d.ellipse((211,100,215,105),fill=DR)
    L=[(184,44,212,76),(192,32,226,66),(212,40,239,74),(200,50,230,80)]
    for g,col in ((0,K),(1,G)):
        for a,b,e,f in L: d.ellipse((a+g,b+g,e-g,f-g),fill=col)
    for x,y in ((192,56),(202,44),(214,40),(226,52),(208,60),(220,66),(196,66),(232,62),(210,70)): d.arc((x-5,y-4,x+5,y+4),190,350,fill=DG)
def floor(im):
    d=ImageDraw.Draw(im); d.rectangle((0,128,255,135),fill=T); d.line((0,128,255,128),fill=B); 
    for x in range(0,256,16): d.line((x,129,x,135),fill=B)
    d.line((0,135,255,135),fill=B)
    d.rectangle((0,136,255,143),fill=B); d.line((0,136,255,136),fill=K); d.line((0,143,255,143),fill=K)
    for x in range(4,256,16): d.ellipse((x,137,x+7,145),fill=K); d.ellipse((x+1,138,x+6,144),fill=Y)
    d.rectangle((0,143,255,143),fill=K)
def wing(im,x0,x1):
    for x in range(x0,x1+1):
        for y in range(16,136):
            p=x%8; im.putpixel((x,y),K if (p==0) else DR if p in(1,2,7) else R)
def pelmet(im):
    for x in range(256):
        import math
        dip=9+int(5*abs(math.sin(math.pi*x/32)))
        for y in range(16):
            p=(x+y//3)%16
            v=DR if p<5 else R
            if y>dip-3: v=Y
            if y==dip-3 or y==dip: v=K
            if y>dip: v=K
            im.putpixel((x,y),v)
def audience_floor(im):
    d=ImageDraw.Draw(im); d.rectangle((0,144,255,191),fill=K)
    for i in range(16): seat(im,i*16,176)
def seat(im,x,y):
    d=ImageDraw.Draw(im); d.rectangle((x+1,y,x+14,y+15),fill=DR); d.line((x+2,y,x+13,y),fill=R); d.line((x+1,y+1,x+1,y+15),fill=R)
    for a,b in ((5,5),(10,5),(7,10)): im.putpixel((x+a,y+b),K); 
STARS=[(66,30),(92,62),(150,66),(176,74),(118,82),(60,44),(148,22),(172,54),(84,86),(246,0)]
def scene(wall):
    im=new(W,H); 
    for x,y in STARS[:-1]: im.putpixel((x,y),Y); im.putpixel((x+1,y),Y); im.putpixel((x,y+1),Y); im.putpixel((x+1,y+1),Y)
    cloud(im,64,24,40); cloud(im,144,24,40); tree(im); bush(im); floor(im)
    if wall is not None: im.paste(wall,(8,48),wall.point(lambda v:255 if v else 0))
    wing(im,0,7); wing(im,240,255); pelmet(im); audience_floor(im)
    return im
COVER=[(0,2,1,15),(30,2,2,15),(8,3,5,3),(18,3,5,3),(13,14,5,3),(25,9,3,8),(23,4,7,6)]
def priority(im,col,row,wall):
    n=sum(1 for p in im.crop((col*8,row*8,col*8+8,row*8+8)).get_flattened_data() if p)
    if row>=17 or row<2: return False
    for a,b,w,h in COVER:
        if a<=col<a+w and b<=row<b+h: return n>=20 if row<16 else (col in(0,30,31))
    if wall=='up' and 1<=col<=7 and 6<=row<=15: return n>=26
    return False
def curtain():
    im=new(W,H)
    for y in range(16,144):
        for x in range(256):
            p=x%16; v=DR if p<4 or p==15 else R
            if p==9 : v=R
            if p==4: v=K
            im.putpixel((x,y),v)
    d=ImageDraw.Draw(im)
    for y,v in ((133,K),(134,Y),(135,Y),(136,Y),(137,K),(138,Y),(139,Y)):
        for x in range(256):
            if y<138 or x%4<2: im.putpixel((x,y),v)
            else: im.putpixel((x,y),K)
    d.rectangle((0,140,255,143),fill=K)
    t="FULL HOUSE"; x0=128-len(t)*6
    for dx,dy,col in ((-2,0,K),(2,0,K),(0,-2,K),(0,2,K),(2,2,K),(-2,-2,K),(2,-2,K),(-2,2,K),(0,0,Y)):
        for i,ch in enumerate(t): glyph(im,ch,x0+i*12+1+dx,65+dy,col,2)
    pelmet(im); audience_floor(im); return im

# ---------------------------------------------------------------- sprites: left halves are mirrored
def half(rows,n):
    im=new(16,n); rows=rows.strip('\n').split('\n'); assert len(rows)==n,(len(rows),n,rows[0])
    for y,r in enumerate(rows):
        r=r.strip(); assert len(r)==8,(y,r)
        for x,ch in enumerate(r): im.putpixel((x,y),KEY[ch]); im.putpixel((15-x,y),KEY[ch])
    return im
def patch(im,y,x,*rows):
    im=im.copy()
    for j,r in enumerate(rows):
        for i,ch in enumerate(r):
            if ch!=' ': im.putpixel((x+i,y+j),KEY[ch])
    return im
GH='''
........
.....KKK
...KKPPP
..KPPPPP
..KPPPPP
.KPPKKPP
.KPPKKPP
.KPPPPPP
.KPPPPKK
.KPPPPPP
KPPPPPPP
KPPPRRPR
KPPPRRRr
KPPPRRPR
KPKPPKPP
.K.KK.KK'''
ghost1=half(GH,16)
ghost2=patch(ghost1,14,0,'KPPKPPKPPKPPKPPK','.KK.KK.KK.KK.KK.')
def whiten(im): return im.point(lambda v:WH if v==P else v)
shock1=patch(whiten(ghost1),4,0,'  KWKKKWWKKKWK  ',' KWWKWKWWKWKWWK ',' KWWKKKWWKKKWWK ',' KWWWWWKKWWWWWK ',' KWWWWKRRKWWWWK ',' KWWWWKKKKWWWWK ')
shock2=patch(whiten(ghost2),4,0,'  KWKKKWWKKKWK  ',' KWWKWKWWKWKWWK ',' KWWKKKWWKKKWWK ',' KWWWWWKKWWWWWK ',' KWWWWKRRKWWWWK ',' KWWWWKKKKWWWWK ')
hold=patch(ghost1,1,0,'.K...KKKKKK...K.','KPK.KPPPPPPK.KPK','KPPKPPPPPPPPKPPK','.KPPPPPPPPPPPPK.','..KPKKPPPPKKPK..')
boo=patch(hold,6,0,'.KPPKKPPPPKKPPK.','.KPPPPKKKKPPPPK.','.KPPPPKRRKPPPPK.','.KPPPPKKKKPPPPK.')
MA='''
........
.....K.K
....KYKY
....KYYY
...KYYYY
..KYYYSS
..KYYSSS
..KYSSKS
..KYSSKS
..KYSSSS
..KYYSSR
.KYYKSSS
.KYYKKSS
..KKMKKS
...KMMMM
..KMMMMM
..KMMKMM
..KMKKMM
..KMKKWW
..KSK.KM
...K.KMM
....KMMM
....KMMM
...KMMMM
...KMMMM
..KMMMMM
..KMMMWM
..KMMMMM
.KMMMMMM
.KMWMMMM
.KWWWWWW
..KKKKKK'''
maud=half(MA,32)
maudtalk=patch(maud,9,6,'SSSS','KRRK','SKKS')
maudwalk=patch(maud,30,1,'KWWWWWWWWWWWWK','.KKKK.....KK..')
maudscare=patch(maudtalk,13,0,'KK..KKKKKKKK..KK','KSK.KMMMMMMK.KSK','KSSKMMMMMMMMKSSK','.KMMMMMMMMMMMMK.','..KKMMMMMMMMKK..','....KMMMMMMK....','....KWWWWWWK....'); maudscare=patch(maudscare,7,5,'WKSSKW','KKSSKK')
GU='''
......KR
.....KRR
.....KRR
....KKKR
...KLLLL
..KLLLLL
..KLKKKK
..KLKSSS
..KLSKSS
..KLSSSS
..KLSBBB
..KKBBKS
...KSSSS
...KKKKK
..KLLKUU
.KLLLUUU
.KLKUUUU
.KLKUUYY
.KLKUUYU
.KLKUUYY
.KSKUUUU
..KKBBBB
...KUUUU
...KUUUU
...KKKKK
....KLLK
....KLLK
....KLLK
....KLLK
...KKLLK
...KLLLK
...KKKKK'''
guy=half(GU,32)
guytalk=patch(guy,11,6,'KKKK','KRRK')
guywalk=patch(guy,25,3,'.KLLK.KLLK','.KLLK.KLLK','KLLK..KLLK','KLLK...KKK','KLLLK.....','KKKKK.....','..........')
guyscare=patch(guytalk,12,0,'KK...KSKKSK...KK','KSK.KKKKKKKK.KSK','KLLKLKUUUUKLKLLK','.KLLLUUUUUULLLK.','..KKUUUUUUUUKK..','...KUUYYYYUUK...','...KUUYUUYUUK...','...KUUYYYYUUK...','...KUUUUUUUUK...'); guyscare=patch(guyscare,7,5,'WKSSKW','WKSSKW')
guysword=patch(guytalk,0,12,'.KK.','KWLK','KWLK','KWLK','KWLK','KWLK','KWLK','KWLK','KWLK','KWLK','YYYY','.KSK','KSSK','KLLK','KLK.','LLK.','KK..','UK..','UK..','UK..','UK..')
guyspoon=patch(guytalk,3,12,'.KK.','KLWK','KLLK','KLLK','.KK.','.KL.','.KL.','.KL.','.KSK','KSSK','KLLK','KLK.','LLK.','KK..','UK..','UK..','UK..','UK..')
guyspoon=patch(guyspoon,18,12,'K...','K...')
sword=new(16,16)
for y,r in enumerate(['..KK............','..KYK...........','KKKYKKKKKKKKKK..','KBBYWWWWWWWWWWK.','KBBYLLLLLLLLLLLK','KKKYKKKKKKKKKKK.','..KYK...........','..KK............']):
    for x,ch in enumerate(r): sword.putpixel((x,y+8),KEY[ch])
moon=new(24,32); d=ImageDraw.Draw(moon)
d.ellipse((0,0,23,23),fill=K); d.ellipse((1,1,22,22),fill=Y); 
for a in ((5,4,8,7),(15,14,19,18),(14,4,16,6)): d.ellipse(a,fill=T)
for x in (7,8,14,15): d.line((x,10,x,11),fill=K)
d.line((9,16,14,16),fill=K); d.point([(8,15),(15,15)],fill=K)
bang=new(8,16); d=ImageDraw.Draw(bang); d.rectangle((1,0,6,15),fill=K); d.rectangle((2,1,5,9),fill=Y); d.rectangle((2,11,5,14),fill=Y)
leave=half('''
.....KKK
....KBBB
...KBBBB
...KBBBB
...KBBBB
...KBBBB
....KSBB
....KKSS
..KKUUKK
.KUUUUUU
.KUUUUUU
KUUUUUUU
KUKUUUUU
KUKUUUUU
KUKUUUUU
KSKUUUUU''',16)
SPR=[('GHOST',[ghost1,ghost2]),('SHOCK',[shock1,shock2]),('HOLD',[hold]),('BOO',[boo]),('MAUD',[maud,maudtalk,maudwalk,maudscare]),('GUY',[guy,guytalk,guywalk,guyscare,guysword,guyspoon]),('SWORD',[sword]),('MOON',[moon]),('BANG',[bang]),('LEAVE',[leave])]

# audience: backs of heads, two frames each (sitting, clapping)
def head(k,clap):
    im=new(16,16,K); d=ImageDraw.Draw(im)
    d.rectangle((1,14,14,15),fill=DR)
    shirt=[U,G,M,SD][k]; d.ellipse((1,10,14,20),fill=shirt); d.rectangle((0,16,15,16)) if 0 else None
    up=-1 if clap else 0
    hair=[B,Y,ST,DR][k]
    d.ellipse((4,3+up,11,11+up),fill=hair)
    d.rectangle((6,10,9,11),fill=SK)
    if k==0: d.ellipse((5,3+up,10,6+up),fill=SK)                   # bald patch
    if k==1: d.ellipse((6,0+up if up else 0,9,3),fill=Y)           # bun
    if k==2: d.rectangle((2,4+up,13,5+up),fill=WH); d.rectangle((5,1+up if up else 1,10,4+up),fill=WH)  # hat
    if k==3: d.rectangle((3,4+up,12,9+up),fill=DR); d.rectangle((4,9+up,5,12),fill=DR); d.rectangle((10,9+up,11,12),fill=DR); d.rectangle((6,10,9,11),fill=SK)
    if clap:
        d.rectangle((0,3,2,6),fill=SK); d.rectangle((13,3,15,6),fill=SK); d.rectangle((1,7,2,11),fill=shirt); d.rectangle((13,7,14,11),fill=shirt)
    return im
def empty():
    im=new(16,16,K); d=ImageDraw.Draw(im); d.rectangle((1,12,14,15),fill=DR); d.line((2,11,13,11),fill=R); return im

# ---------------------------------------------------------------- conversion
tiles=[]; index={}
def planes(px):
    out=bytearray()
    for y in range(8):
        for p in range(4): out.append(sum(((px[y*8+x]>>p)&1)<<(7-x) for x in range(8)))
    return bytes(out)
FREE=[]
def tile(px):
    px=tuple(px)
    for fl,q in ((0,px),(2,tuple(px[y*8+7-x] for y in range(8) for x in range(8))),(4,tuple(px[(7-y)*8+x] for y in range(8) for x in range(8))),(6,tuple(reversed(px)))):
        if q in index: return index[q],fl
    if FREE: n=FREE.pop(0); tiles[n]=px
    else: n=len(tiles); tiles.append(px)
    index[px]=n; return n,0
def cells(im,col,row,w,h,pri=lambda c,r:False,pal=lambda c,r:0):
    out=[]
    for r in range(row,row+h):
        for cc in range(col,col+w):
            t,fl=tile(im.crop((cc*8,r*8,cc*8+8,r*8+8)).get_flattened_data()); out.append((t,fl|(8 if pal(cc,r) else 0)|(16 if pri(cc,r) else 0)))
    return out
tile([0]*64); tile([K]*64)
FONT=len(tiles)
for i in range(64):
    g=new(8,8,K); glyph(g,chr(32+i),1,0,WH); px=tuple(g.get_flattened_data())
    if i and chr(32+i) not in GL: FREE.append(len(tiles)); tiles.append(px); continue
    index.setdefault(px,len(tiles)); tiles.append(px)
brt=lambda c,r: r<2 or r>=17
up=scene(castle(0)); ln=scene(castle(5)); dn=scene(fallen()); cu=curtain()
maps={}
maps['stage']=cells(up,0,0,32,24,lambda c,r:priority(up,c,r,'up'),brt)
maps['curtain']=cells(cu,0,0,32,24,lambda c,r:2<=r<17,brt)
a=CAST
maps['wallup']=cells(up,*a,lambda c,r:priority(up,c,r,'up'),brt)
maps['walllean']=cells(ln,*a,lambda c,r:priority(ln,c,r,'up'),brt)
maps['walldown']=cells(dn,*a,lambda c,r:priority(dn,c,r,None),brt)
hd=[]
for k in range(4):
    for cl in (0,1): hd+=cells(head(k,cl),0,0,2,2,pal=lambda c,r:1)
hd+=cells(empty(),0,0,2,2,pal=lambda c,r:1); maps['heads']=hd
nbg=len(tiles)
spr=[]; eq=[]
for name,frames in SPR:
    eq.append((f'SP_{name}',len(spr)))
    for im in frames:
        w,h=im.size
        for y in range(0,h,16):
            for x in range(0,w,8):
                for yy in (y,y+8): spr.append(tuple(im.crop((x,yy,x+8,yy+8)).get_flattened_data()))
print('background tiles',nbg,'sprite tiles',len(spr))
# sprites live from tile 256; spare background tiles go after them
SB=256
assert len(spr)<=192
low=tiles[:256]; high=tiles[256:]; room=192-len(spr); assert len(high)<=room,(len(high),room)
remap=lambda t: t if t<256 else 256+len(spr)+t-256
(OUT/'tiles_lo.bin').write_bytes(b''.join(map(planes,low)))
(OUT/'tiles_hi.bin').write_bytes(b''.join(map(planes,spr+high)))
for k,v in maps.items(): (OUT/f'{k}.bin').write_bytes(b''.join(bytes((remap(t)&255,fl|(remap(t)>>8))) for t,fl in v))
(OUT/'art.inc').write_text(''.join(f'{n} equ {v}\n' for n,v in eq)+f'FONT equ {FONT}\nTLO equ {len(low)*32}\nTHI equ {(len(spr)+len(high))*32}\n'+'pal_lit: db '+','.join(map(str,LIT))+'\npal_dim: db '+','.join(map(str,DIM))+'\n')
# ---------------------------------------------------------------- pictures to look at
def show(im,pal,s=3,bg=None):
    o=Image.new('RGB',im.size); o.putdata([rgb(pal[v]) if v or bg is None else bg for v in im.get_flattened_data()]); return o.resize((im.width*s,im.height*s),0)
mock=show(up,DIM,1); lit=show(up,LIT,1)
HW=[0,0,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5]
for r in range(24):
    for cc in range(32):
        if r<2 or r>=17 or 10-HW[r]<=cc-1<10+HW[r]: mock.paste(lit.crop((cc*8,r*8,cc*8+8,r*8+8)),(cc*8,r*8))
def put(im,x,y):
    o=show(im,LIT,1); mock.paste(o,(x,y),im.point(lambda v:255 if v else 0))
put(maud,80,100); put(guy,160,100); put(ghost1,108,40); put(sword,224,120); put(moon,112,60)
for i in range(16):
    h=head((i*7//3)%4,0); mock.paste(show(h,LIT,1),(i*16,160))
mock.resize((768,576),0).save(LOOK/'mock.png')
sheet=Image.new('RGB',(16*18,100),(60,90,140)); x=0
for n,fr in SPR:
    for im in fr:
        y=0 if im.height==32 else 40
        o=show(im,LIT,1); sheet.paste(o,(x%288,y),im.point(lambda v:255 if v else 0)); x+=im.width+1
for k in range(4):
    for cl in(0,1): sheet.paste(show(head(k,cl),LIT,1),(k*36+cl*17,70))
sheet.resize((288*4,400),0).save(LOOK/'sheet.png'); show(cu,LIT,2).save(LOOK/'curtain.png'); show(ln,LIT,2).save(LOOK/'lean.png')
