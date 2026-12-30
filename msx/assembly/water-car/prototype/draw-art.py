"""The hillside, its stations and the two funicular lines. One 256x192 picture in
Screen 2 (two colours in each 8x1 strip) and 16x16 one-colour sprites. Writes
art/*.bin, art/spr.inc and, for a look, build/mock-up.png."""
import os
from PIL import Image, ImageDraw
PAL=[(0,0,0),(0,0,0),(33,200,66),(94,220,120),(84,85,237),(125,118,252),(212,82,77),(66,235,245),(252,85,84),(255,121,120),(212,193,84),(230,206,128),(33,176,59),(201,91,186),(204,204,204),(255,255,255)]
K,MG,LG,DB,LB,DR,CY,RD,LR,DY,LY,GN,MA,GY,WH=range(1,16)
FONT={'0':"01110 10011 10101 11001 10001 01110",'1':"00100 01100 00100 00100 00100 01110",'2':"01110 10001 00110 01100 11000 11111",'3':"11110 00001 01110 00001 00001 11110",'4':"00110 01010 10010 11111 00010 00010",'5':"11111 10000 11110 00001 10001 01110",'6':"01110 10000 11110 10001 10001 01110",'7':"11111 00001 00010 00100 01000 01000",'8':"01110 10001 01110 10001 10001 01110",'9':"01110 10001 01111 00001 00010 01100",
'A':"01110 10001 10001 11111 10001 10001",'B':"11110 10001 11110 10001 10001 11110",'C':"01111 10000 10000 10000 10000 01111",'D':"11110 10001 10001 10001 10001 11110",'E':"11111 10000 11110 10000 10000 11111",'F':"11111 10000 11110 10000 10000 10000",'G':"01110 10000 10111 10001 10001 01110",'H':"10001 10001 11111 10001 10001 10001",'I':"01110 00100 00100 00100 00100 01110",'J':"00001 00001 00001 10001 10001 01110",'K':"10001 10010 11100 10010 10001 10001",'L':"10000 10000 10000 10000 10000 11111",'M':"10001 11011 10101 10001 10001 10001",'N':"10001 11001 10101 10011 10001 10001",'O':"01110 10001 10001 10001 10001 01110",'P':"11110 10001 11110 10000 10000 10000",'Q':"01110 10001 10001 10101 10010 01101",'R':"11110 10001 11110 10100 10010 10001",'S':"01111 10000 01110 00001 00001 11110",'T':"11111 00100 00100 00100 00100 00100",'U':"10001 10001 10001 10001 10001 01110",'V':"10001 10001 10001 01010 01010 00100",'W':"10001 10001 10101 10101 11011 10001",'X':"10001 01010 00100 00100 01010 10001",'Y':"10001 10001 01010 00100 00100 00100",'Z':"11111 00010 00100 01000 10000 11111",
':':"00000 00100 00000 00000 00100 00000",'.':"00000 00000 00000 00000 00100 00000",',':"00000 00000 00000 00100 00100 01000",'!':"00100 00100 00100 00100 00000 00100",'?':"01110 10001 00110 00100 00000 00100","'":"00100 00100 00000 00000 00000 00000",'-':"00000 00000 01110 00000 00000 00000",'+':"00000 00100 01110 00100 00000 00000",'/':"00001 00010 00100 01000 10000 00000"}
SKY,GROUND,WALL,BAND=CY,GN,LY,K
im=Image.new('P',(256,192),SKY); d=ImageDraw.Draw(im); px=im.load()
def rect(x0,y0,x1,y1,c): d.rectangle((x0,y0,x1-1,y1-1),fill=c)

# Each line: the car's lowest corners lie on x+y = C, with the car at p (0 bottom .. 72 top)
# drawn at x = BX+p, top y = Y0-p. The track is the band 1..10 below that, split
# into two tracks around the middle where the cars pass.
LINES=[(24,160),(160,88)]
LEN=72
def loop(p):
    d=min(p-22,50-p)
    return max(0,min(4,d//2))
def onband(x,y):
    for bx,y0 in LINES:
        if not bx<=x<bx+LEN+16: continue
        q=x-bx-8                                 # the car whose middle is over x
        q=max(0,min(LEN,q))
        C=bx+y0+20
        o=loop(q)
        if 1-2*o<=x+y-C<=10+2*o: return True    # one wide bed where the tracks split, so no strip has three colours
    return False
def ground_top(x):
    if x<24: return 184
    if x<112: return 204-x+1
    if x<160: return 104
    if x<248: return 268-x+1
    return 17
for x in range(256):
    for y in range(ground_top(x),192): px[x,y]=GROUND
for x in range(256):
    for y in range(192):
        if onband(x,y): px[x,y]=BAND

# the town at the foot of the hill: a street and houses
rect(0,176,24,184,GY)
for x in range(0,24):
    for y in range(176,184):
        if px[x,y]==GROUND: px[x,y]=GY
def house(x,w,top,wall,roof):
    rect(x,top,x+w,176,wall); rect(x,top-8,x+w,top,roof)
    for wx in range(x+4,x+w-4,8): rect(wx,top+8,wx+4,top+16,K)
house(0,16,144,LR,DR); house(16,8,152,WH,DR)
# the town station, dug in under the line: people wait in front of its wall
rect(56,156,104,160,DR); rect(56,160,104,176,WALL); rect(48,176,112,184,GY)
for x in range(24,112):
    for y in range(176,184):
        if px[x,y]==GROUND: px[x,y]=GY
# the middle station: a platform between the two lines, under a roof
rect(104,80,168,88,DR); rect(112,88,160,104,WALL); rect(112,104,160,112,DY)
# the top station, built out over the line on posts
rect(168,16,256,32,WALL); rect(168,32,240,36,DY)
for x in (184,208):
    for y in range(36,ground_top(x)):
        if px[x,y]==SKY:
            for i in range(4): px[x+i,y]=K
# cisterns and levers are drawn by the program: keep their cells black
for cx,cy in ((12,9),(12,10),(11,9),(22,2),(22,3),(21,2)): rect(cx*8,cy*8,cx*8+8,cy*8+8,K)
rect(99,88,101,ground_top(100),K)                 # the lower cistern's post
# status line and message line
rect(0,0,256,16,K); rect(0,184,256,192,K)

def strips(img,name):
    """Pattern and colour bytes; complains about any strip with three colours."""
    p=img.load(); pat=bytearray(6144); col=bytearray(6144); bad=[]
    for ty in range(24):
        for tx in range(32):
            for r in range(8):
                y=ty*8+r; c=[p[tx*8+i,y] for i in range(8)]; s=sorted(set(c),key=lambda v:(-c.count(v),v))
                if len(s)>2: bad.append((tx*8,y,s)); s=s[:2]
                bgc=s[0]; fg=s[1] if len(s)>1 else s[0]
                o=ty*256+tx*8+r; pat[o]=sum((v!=bgc)<<(7-i) for i,v in enumerate(c)); col[o]=fg<<4|bgc
                for i,v in enumerate(c):
                    if v not in s: pat[o]|=1<<(7-i); p[tx*8+i,y]=fg
    if bad: print(name,'has',len(bad),'strips with a third colour, dropped:',bad[:6])
    return bytes(pat),bytes(col)
P,C=strips(im,'hillside')
open('art/pat.bin','wb').write(P); open('art/col.bin','wb').write(C)
font=bytearray()
for c in range(32,96):
    g=FONT.get(chr(c)); font+=bytes([0]+[int(r,2)<<2 for r in g.split()]+[0]) if g else bytes(8)
open('art/font.bin','wb').write(font)
# a waiting person, head cell then body cell, in four poses: calm, hands on hips, and two of waving to be noticed
FACE=["........","...##...","..####..","..####..","...##..."]
CALM=FACE+["..####..",".######.",".######.", ".######.",".######.",".######.","..####..","..#..#..","..#..#..","..#..#..",".##..##."]
HIPS=FACE+[".######.","##.##.##","#..##..#", "#..##..#","##.##.##",".######.","..####..","..#..#..","..#..#..","..#..#..",".##..##."]
UP=["#......#","#..##..#","#.####.#","#.####.#","##.##.##",".######.","..####..","..####..", "..####..","..####..","..####..","..####..","..#..#..","..#..#..","..#..#..",".##..##."]
OUT=FACE+["##.##.##",".######.","..####..", "..####..","..####..","..####..","..####..",".##..#..",".#...#..",".....#..","....##.."]
LEVER=["........",".....##.",".....##.","....#...","...#....","..#.....",".######.",".######."]
cell=lambda rows: bytes(int(r.replace('#','1').replace('.','0'),2) for r in rows)
open('art/person.bin','wb').write(b''.join(cell(p[:8])+cell(p[8:]) for p in (CALM,HIPS,UP,OUT))); open('art/lever.bin','wb').write(cell(LEVER))

# ---------------------------------------------------------------- sprites
# A car climbs in three steps: three compartments, each 6x6, the lowest at the left. Each has
# a window (rows 1-2) over a water tank (rows 3-4). The shell is one sprite; the glass
# sprite on top fills the windows, with a head cut out for each passenger, and the tanks.
BOXES=[(5*k,10-5*k) for k in range(3)]
def shell():
    g=[[0]*16 for _ in range(16)]
    for x0,y0 in BOXES:
        for y in range(6):
            for x in range(6): g[y0+y][x0+x]=1
    return g
def glass(people,water):
    g=[[0]*16 for _ in range(16)]
    for k,(x0,y0) in enumerate(BOXES):
        for y in (1,2):                          # the window, with a head in it
            for x in range(1,5):
                head=k<people and 2<=x<=3
                if not head: g[y0+y][x0+x]=1
        if water>k*4/3:                          # the tank below it, filling from the lowest
            for y in (3,4):
                for x in range(1,5): g[y0+y][x0+x]=1
    return g
def enc(r): return bytes(int(''.join(str(v) for v in l[a:a+8]),2) for a in (0,8) for l in r)
names=[]; data=b''
def add(n,r):
    global data
    names.append(n); data+=enc(r)
add('S_shell',shell())
for pp in range(4):
    for w in range(4): add(f'S_glass{pp}{w}',glass(pp,w))
open('art/spr.bin','wb').write(data); open('art/spr.inc','w').write(''.join(f'{n} equ {i*4}\n' for i,n in enumerate(names)))
print('sprites',len(names),'of 64')
# mock-up: cars at both ends of both lines, a queue at each station
os.makedirs('build',exist_ok=True)
m=im.copy(); q=m.load()
def sprite(r,x,y,c):
    for yy,l in enumerate(r):
        for xx,v in enumerate(l):
            if v and 0<=x+xx<256 and 0<=y+yy<192: q[x+xx,y+yy]=c
for bx,y0 in LINES:
    for p,(pp,w) in ((0,(3,0)),(LEN,(1,3))):
        o=loop(p); sprite(shell(),bx+p+o,y0-p+o,RD); sprite(glass(pp,w),bx+p+o,y0-p+o,LB)
    p=33; o=loop(p); sprite(shell(),bx+p+o,y0-p+o,RD); sprite(glass(2,2),bx+p+o,y0-p+o,LB)
    p=LEN-33; o=loop(p); sprite(shell(),bx+p-o,y0-p-o,RD); sprite(glass(3,0),bx+p-o,y0-p-o,LB)
for cx,cy,n in ((7,20,4),(14,11,2),(19,11,2),(28,2,3)):
    for i in range(n):
        x=(cx+(i if cx in (7,14) else -i))*8
        for yy,r in enumerate(CALM):
            for xx,ch in enumerate(r):
                if ch=='#': q[x+xx,cy*8+yy]=(DB,DR,MA,K)[i%4]
m.putpalette([v for c in PAL for v in c]); m.convert('RGB').resize((1024,768),0).save('build/mock-up.png')
