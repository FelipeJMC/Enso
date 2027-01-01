import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
W,H=224,288
def hx(s): return tuple(int(s[i:i+2],16) for i in (0,2,4))
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
# ---------- suelo que se repite en vertical ----------
def noise(w,h,cx,cy,seed):
    r=np.random.RandomState(seed); g=r.rand(cy,cx+2)
    ys=np.arange(h)/h*cy; xs=np.arange(w)/w*cx
    y0=ys.astype(int); x0=xs.astype(int); fy=ys-y0; fx=xs-x0
    fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
    a=g[y0%cy][:,x0]; b=g[y0%cy][:,x0+1]; c=g[(y0+1)%cy][:,x0]; d=g[(y0+1)%cy][:,x0+1]
    fy=fy[:,None]; fx=fx[None,:]
    return (a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d*fx)*fy
def ground(h=576,W=W,cells=((5,13),(11,28),(28,72)),bends=(1,3,2),trees_n=1500,towns=((34,150),(46,430))):
    a,b,c=cells
    n=noise(W,h,*a,3)*.6+noise(W,h,*b,4)*.28+noise(W,h,*c,9)*.12
    yy=np.arange(h)[:,None]; xx=np.arange(W)[None,:]
    mid=W*.60+np.sin(yy/h*2*bends[0]*math.pi)*46+np.sin(yy/h*2*bends[1]*math.pi+1)*13
    wid=19+6*np.sin(yy/h*2*bends[2]*math.pi)
    d=np.abs(xx-mid)-wid+(n-.5)*26
    th=np.tile(BAYER,(h//4+1,W//4+1))[:h,:W]
    grass=[hx(c) for c in("2c5a34","356b3a","417c40","559048")]
    lv=np.clip((n-.25)*6.2+th-.5,0,3.99).astype(int)
    img=np.array(grass)[lv]
    sand=d<9; img[sand]=hx("c9a866"); img[(d<9)&(d>6.5)]=hx("8a7a44"); img[(d<5)&(d>3.4)]=hx("dfc68a")
    wat=[hx(c) for c in("16407a","1d5596","2a72b4")]
    wl=np.clip((d+13)/7+th-.5,0,2.99).astype(int); w=d<3.4
    img[w]=np.array(wat)[wl][w]; img[(d<3.4)&(d>1.4)]=hx("bfe6ee")
    im=Image.fromarray(img.astype("uint8")); dr=ImageDraw.Draw(im)
    rnd=random.Random(5)
    for _ in range(90):
        x=rnd.randrange(W);y=rnd.randrange(h)
        if d[y,x]<-6: dr.line([x,y,x+rnd.randrange(3,8),y],fill=hx("5aa0d0"))
    trees=[]
    for _ in range(trees_n):
        x=rnd.randrange(-4,W+4);y=rnd.randrange(h)
        if d[y,min(W-1,max(0,x))]>15 and n[y,min(W-1,max(0,x))]>.5: trees.append((y,x,rnd.choice([5,6,7,8])))
    def tree(x,y,r):
        for oy in(-h,0,h):
            Y=y+oy
            if Y<-20 or Y>h+20: continue
            dr.ellipse([x-r+3,Y-r+4,x+r+3,Y+r+4],fill=hx("1c3d2a"))
            dr.ellipse([x-r,Y-r,x+r,Y+r],fill=hx("14301f"))
            dr.ellipse([x-r+1,Y-r+1,x+r-1,Y+r-1],fill=hx("25663a"))
            dr.ellipse([x-r+1,Y-r+1,x+r-3,Y+r-3],fill=hx("37874a"))
            dr.ellipse([x-r+2,Y-r+2,x,Y],fill=hx("62b25a"))
            dr.point([(x-r+3,Y-r+3),(x+1,Y+1),(x-1,Y+2)],fill=hx("a4d878"))
    for y,x,r in sorted(trees): tree(x,y,r)
    # caserío y camino
    def house(x,y,c1,c2,c3):
        dr.rectangle([x+3,y+4,x+21,y+18],fill=hx("1f4029"))
        dr.rectangle([x,y,x+18,y+14],fill=hx("2a1a1c"))
        dr.rectangle([x+1,y+1,x+17,y+6],fill=hx(c1)); dr.rectangle([x+1,y+7,x+17,y+13],fill=hx(c2))
        for i in range(2,17,3): dr.line([x+i,y+2,x+i,y+5],fill=hx(c3))
        dr.line([x+1,y+7,x+17,y+7],fill=hx("f2d9a0")); dr.rectangle([x+12,y+2,x+14,y+5],fill=hx("5a5560"))
    for cx,cy in towns:
        dr.ellipse([cx-30,cy-24,cx+40,cy+36],fill=hx("8f8448")); dr.ellipse([cx-28,cy-22,cx+38,cy+34],fill=hx("b39a5c"))
        for k in range(60): dr.point((cx-22+rnd.randrange(54),cy-16+rnd.randrange(44)),fill=hx("d3bd80"))
        house(cx-20,cy-14,"d8583e","a83632","7c2430"); house(cx+10,cy-8,"4f86c6","315c9c","234274"); house(cx-10,cy+12,"d8583e","a83632","7c2430")
    return im
# ---------- sprites: se dibuja media figura y se refleja ----------
class Sp:
    def __init__(s,w,h): s.w,s.h=w,h; s.im=Image.new("RGBA",(w,h)); s.d=ImageDraw.Draw(s.im)
    def poly(s,c,p): s.d.polygon([(x,y) for x,y in p],fill=hx(c)+(255,))
    def line(s,c,p,w=1): s.d.line(p,fill=hx(c)+(255,),width=w)
    def ell(s,c,b): s.d.ellipse(b,fill=hx(c)+(255,))
    def px(s,c,*p): s.d.point(p,fill=hx(c)+(255,))
def finish(sp,out="1a1020"):
    a=np.array(sp.im); w=sp.w; half=w//2
    a[:,half:]=a[:,:half][:,::-1]
    al=a[...,3]>0; e=np.zeros_like(al)
    p=np.pad(al,1)
    nb=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]
    e=nb&~al; a[e]=hx(out)+(255,)
    return Image.fromarray(a)
def griffin(t):
    s=Sp(60,54); k=[0,3,6,3][t%4]           # aleteo: la punta se pliega
    tip=(3+k,19+k); 
    # plumas de vuelo (oscuras), cobertoras, borde claro
    s.poly("7a3f22",[(27,17),(16,12),tip,(2+k,27+k),(6+k,26+k),(6+k,32+k),(11+k,29+k),(12+k,35+k//2),(17,31),(19,36),(23,31),(28,33)])
    s.poly("b4672c",[(28,16),(17,11),(5+k,18+k),(4+k,24+k),(12,23+k//2),(18,26),(28,27)])
    s.poly("e39a42",[(28,15),(18,11),(7+k,17+k),(7+k,20+k),(16,18),(28,22)])
    s.line("ffd98a",[(27,14),(18,11),(8+k,17+k)])
    for i in range(4): s.line("4d2619",[(9+k+i*4,25+k-i),(8+k+i*4,31+k-i)])
    for i in range(3): s.line("8c4c24",[(12+i*5,20+(2-i)*k//3),(11+i*5,24)])
    s.line("a8692c",[(29,40),(29,48)],2); s.ell("6b3418",[26,46,33,52]); s.px("c98040",(28,48),(29,49))
    s.poly("a5622a",[(25,34),(22,40),(24,43),(28,40)])                       # patas
    s.ell("c9853a",[23,18,36,43]); s.ell("e8ab55",[25,19,34,36]); s.line("f8d488",[(28,21),(28,32)])
    s.rect=None
    s.d.rectangle([24,22,35,31],fill=hx("2b57a8")+(255,)); s.d.rectangle([25,23,34,28],fill=hx("4b86dc")+(255,)); s.line("ffcf4a",[(24,31),(35,31)])
    s.ell("8a2230",[25,24,34,34]); s.ell("cf3b40",[26,24,33,31]); s.ell("d8dce8",[27,20,32,26]); s.px("ffffff",(28,21),(28,22)); s.px("7c86a8",(29,25))
    s.poly("c8bca8",[(25,20),(22,17),(25,16),(23,13),(26,13),(30,20)])            # gola de plumas
    s.ell("e8e2d6",[25,8,34,20]); s.ell("ffffff",[26,8,33,16]); s.px("c8bca8",(26,16),(28,18),(27,14))
    s.poly("b8661c",[(26,9),(27,4),(29,0),(30,0),(30,10)]); s.poly("f2a62c",[(27,9),(28,4),(29,1),(30,1),(30,9)]); s.line("ffe07a",[(29,3),(29,7)])
    s.px("1a1020",(26,10),(26,11),(27,11)); s.px("f2a62c",(27,10))
    return finish(s)
def gyro(t):  # girocóptero goblin
    s=Sp(34,36)
    s.poly("3e5c34",[(16,8),(9,12),(8,20),(12,26),(16,27)]); s.poly("5f8a44",[(16,9),(11,12),(10,18),(16,20)]); s.line("a2c860",[(14,10),(11,14)])
    s.poly("5a3a2c",[(8,15),(2,17),(2,21),(8,21)]); s.line("a8704a",[(3,18),(8,17)]); s.d.rectangle([3,20,5,27],fill=hx("8a8e9c")+(255,)); s.px("e0e4f0",(3,21),(3,24)); s.px("ff9a30",(4,27))
    s.ell("2a3440",[12,18,21,27]); s.ell("78c8d8",[13,19,20,25]); s.px("e8ffff",(14,20),(15,20)); s.ell("78b83c",[14,21,19,25]); s.px("1a1020",(15,23))
    s.line("4a4e5c",[(16,8),(16,2)],2); s.poly("b83a34",[(16,1),(11,3),(16,5)])
    im=finish(s); d=ImageDraw.Draw(im); a=t*math.pi/8+.3
    for q in(0,math.pi/2):
        x,y=math.cos(a+q)*15,math.sin(a+q)*13; d.line([17-x,15-y,17+x,15+y],fill=hx("d8dce8")+(255,)); d.line([17-x*.6,16-y*.6,17+x*.6,16+y*.6],fill=hx("7c8498")+(255,))
    d.rectangle([15,13,18,16],fill=hx("ffcf4a")+(255,)); return im
def harpy(t):
    s=Sp(40,30);k=[0,2,4,2][t%4]
    s.poly("3a2258",[(18,10),(10,5),(1+k,8+k),(2+k,16+k),(6+k,14+k),(7+k,19+k),(12,16),(18,20)]); s.poly("6e3c98",[(18,10),(10,6),(3+k,9+k),(8,13),(18,16)]); s.line("c07ae0",[(17,9),(10,6),(4+k,9+k)])
    s.ell("5a2f80",[15,8,24,24]); s.ell("b078d0",[17,12,22,21]); s.ell("f0b890",[16,15,23,23]); s.px("ff4040",(18,20)); s.poly("f0a030",[(18,23),(19,28),(19,23)]); s.poly("d83878",[(16,16),(19,11),(19,16)])
    return finish(s)
def airship(t): # jefe: dirigible
    s=Sp(150,92)
    s.poly("4a2c22",[(40,20),(14,28),(12,52),(40,50)]); s.poly("7c4c30",[(40,22),(17,30),(16,42),(40,38)]); s.line("c48a50",[(39,22),(17,30)])
    for x in(14,26):
        s.d.rectangle([x-3,46,x+4,64],fill=hx("4c5264")+(255,)); s.d.rectangle([x-2,47,x,63],fill=hx("aab2c8")+(255,)); s.d.rectangle([x-3,60,x+4,62],fill=hx("ffcf4a")+(255,)); s.ell("14101c",[x-2,62,x+3,67])
    s.ell("551a24",[36,1,113,87]); s.ell("8c2630",[38,2,111,83]); s.ell("bc3a38",[44,6,105,71]); s.ell("dc5a46",[50,9,99,49]); s.ell("f28a60",[54,13,76,33])
    for x in(46,57,67): s.d.arc([x,0,150-x,88],90,270,fill=hx("6c1c28")+(255,))
    s.d.rectangle([38,38,75,45],fill=hx("2a2c3c")+(255,)); s.d.rectangle([38,38,75,40],fill=hx("70788e")+(255,))
    for x in range(41,75,6): s.px("ffe9a0",(x,42),(x+1,42))
    s.ell("2a2230",[58,48,91,81]); s.ell("ffcf4a",[60,50,89,79]); s.ell("a87420",[62,52,87,77]); s.ell("3a1a20",[64,54,85,75])
    c=["ff5a30","ff8c40","ffd070","ff8c40"][t%4]; s.ell(c,[67,57,82,72]); s.ell("fff2c0",[71,61,78,68])
    s.poly("d8dce8",[(50,76),(47,90),(54,80)]); s.poly("d8dce8",[(62,82),(62,91),(68,82)])
    im=finish(s); d=ImageDraw.Draw(im)
    for cx,sg in((8,1),(141,-1)):                                            # hélices a los lados
        an=sg*t*math.pi/4+.4
        for q in(0,math.pi/2):
            x,y=math.cos(an+q)*7,math.sin(an+q)*11; d.line([cx-x,40-y,cx+x,40+y],fill=hx("d8dce8")+(255,))
        d.ellipse([cx-2,38,cx+2,42],fill=hx("ffcf4a")+(255,),outline=hx("1a1020")+(255,))
    return im
def shadow(im,f=.5):
    a=np.array(im); o=np.zeros_like(a); o[a[...,3]>0]=(8,20,22,105); r=Image.fromarray(o); return r.resize((max(1,int(im.width*f)),max(1,int(im.height*f))),0)
def cloud(seed,w,h):
    r=random.Random(seed); m=Image.new("L",(w,h)); d=ImageDraw.Draw(m)
    bl=[(r.randrange(12,w-12),r.randrange(max(15,h//3),h-9),r.randrange(6,11)) for _ in range(w//4)]
    im=Image.new("RGBA",(w,h)); e=ImageDraw.Draw(im)
    for off,c,sh in((0,"9ab8d8",0),(-2,"d4e6f4",1),(-4,"ffffff",3)):
        for x,y,q in bl: e.ellipse([x-q+sh-1,y-q+off+sh,x+q-sh-1,y+q+off-sh],fill=hx(c)+(255,))
    a=np.array(im); th=np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]; a[...,3]=np.where((a[...,3]>0),205,0); return Image.fromarray(a)
def boom(t):
    im=Image.new("RGBA",(52,52)); d=ImageDraw.Draw(im); r=random.Random(7); q=min(1,t/10); bl=[]
    for i in range(13):
        an=i*2.4; R=(3+17*q)*math.sqrt((i+.5)/13)*(.8+r.random()*.35); bl.append((26+math.cos(an)*R,26+math.sin(an)*R,(5+5*min(1,q*3))*(1-max(0,q-.35)*1.25)*(.8+r.random()*.4)))
    for c,g,k in(("3a2030",2,0),("8a3030",1,0),("e8502c",0,0),("ffa030",-2,-1),("ffe070",-4-q*3,-1),("ffffff",-6-q*9,-2)):
        for x,y,z in bl:
            z+=g
            if z>.5: d.ellipse([x-z+k,y-z+k,x+z+k,y+z+k],fill=hx(c)+(255,))
    return im
def orb(t,c=("7a1440","ff4a7a","ffd0e0")):
    im=Image.new("RGBA",(9,9)); d=ImageDraw.Draw(im); d.ellipse([0,0,8,8],fill=hx(c[0])+(255,)); d.ellipse([1,1,7,7],fill=hx(c[1])+(255,)); g=t%2; d.ellipse([3-g,3-g,5,5],fill=hx(c[2])+(255,)); return im
def shot():
    im=Image.new("RGBA",(5,13)); d=ImageDraw.Draw(im); d.polygon([(2,0),(4,4),(4,9),(2,12),(0,9),(0,4)],fill=hx("2a78d8")+(255,)); d.line([2,1,2,10],fill=hx("e8ffff")+(255,)); d.line([1,4,1,8],fill=hx("7ad0ff")+(255,)); return im
def balloon(t):  # globo bombardero
    s=Sp(46,60)
    s.line("5a3a24",[(14,34),(18,46)]); s.line("5a3a24",[(19,37),(20,46)])
    s.ell("123c48",[2,1,43,40]); s.ell("1f6a74",[3,1,42,38]); s.ell("2f97a0",[5,2,40,33]); s.ell("54c0c0",[8,3,34,24])
    for x,c,d in((14,"b99a68","e9dcb4"),(21,"cdb07c","fff3d0")):   # gajos claros
        s.d.polygon([(22,2),(x-5 if x<20 else 20,12),(x-5 if x<20 else 20,26),(22,39),(23,39),(x,28),(x,12),(23,2)],fill=hx(c)+(255,))
        s.d.line([(22,3),(x-3 if x<20 else 21,13),(x-3 if x<20 else 21,22)],fill=hx(d)+(255,),width=2)
    s.line("123c48",[(4,26),(12,31),(23,33)]); s.line("ffcf4a",[(4,25),(12,30),(23,32)])
    s.px("d8fff8",(11,8),(12,7),(13,6),(10,10))
    s.d.rectangle([14,46,31,55],fill=hx("5a3520")+(255,)); s.d.rectangle([15,47,31,51],fill=hx("9a6236")+(255,)); s.line("d09a58",[(14,46),(31,46)])
    for x in(17,20): s.line("5a3520",[(x,48),(x,51)])
    s.ell("78b83c",[19,41,26,48]); s.px("1a1020",(21,44)); s.poly("78b83c",[(19,43),(15,42),(19,45)])
    k=t%2; s.ell("2a2c3c",[19,52+k,26,58+k]); s.px("aab2c8",(21,53+k),(21,54+k))
    return finish(s)
def white(im):  # destello al recibir un disparo
    a=np.array(im); m=a[...,3]>0; a[m]=(255,244,224,255); return Image.fromarray(a)
def small_boom(t):
    im=Image.new("RGBA",(28,28)); d=ImageDraw.Draw(im); q=t/7; r=random.Random(3)
    for c,g in(("3a2030",2),("c8402a",1),("ffa030",-1),("fff0a0",-3-q*2)):
        for i in range(6):
            an=i*2.4+.5; R=2+8*q*(.7+(i%3)*.2); z=(5.5-i%2)*(1-max(0,q-.3)*1.35)+g*.8
            if z>.6: x,y=14+math.cos(an)*R,14+math.sin(an)*R; d.ellipse([x-z,y-z,x+z,y+z],fill=hx(c)+(255,))
    return im
def outline(im,out="1a1020"):
    a=np.array(im); al=a[...,3]>0; p=np.pad(al,1); e=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~al; a[e]=hx(out)+(255,); return Image.fromarray(a)
PAL={"w":"ffffff","W":"d8dce8","g":"9aa4c0","r":"e8384a","R":"a01c34","p":"ffc8cc","b":"3a6ad8","B":"1f3f94","c":"a8d8ff","y":"ffcf4a","Y":"b87a1c","l":"fff3b0","k":"343850","o":"f2882c","d":"4a4460","D":"2c2840"}
def bits(rows):  # dibujo a mano, una letra por píxel, con su borde
    w=max(map(len,rows)); im=Image.new("RGBA",(w+2,len(rows)+2))
    for y,l in enumerate(rows):
        for x,c in enumerate(l):
            if c in PAL: im.putpixel((x+1,y+1),hx(PAL[c])+(255,))
    return outline(im)
def feather(): return bits([
"..........ww",
"........wwpp",
"......wwwppr",
".....wwwpprr",
"....wwwpprr.",
"...wwwpprrr.",
"..wwwpprrR..",
"..wwpprrR...",
".wwpprrR....",
".wpprRR.....",
".yprR.......",
".yy.........",
"y..........."])
def shield(): return bits([
"ww...yy...gg",
"wbbbbyybbbBg",
"wbccbyybbbBg",
"wbcbbyybbbBg",
"yyyyylyyyyYY",
"wbbbbyybbBBg",
"wbbbbyybbBBg",
".wbbbyybBBg.",
".wbbbyybBBg.",
"..wbbyyBBg..",
"...wbyyBg...",
"....wyYg...."])
def bomb_item(): return bits([
".......yl.o.",
"......o..y..",
"....WW......",
"...kggk.....",
"..kkkkkkk...",
".kkggkkkkk..",
".kgwgkkkkD..",
"kkggkkkkkDD.",
"kkkkkkkkkDD.",
".kkkkkkkDD..",
".kkkkkkDDD..",
"..DDDDDDD..."])
def coin(t):
    w=(10,7,2,7)[t%4]; im=Image.new("RGBA",(12,12)); d=ImageDraw.Draw(im); x=(12-w)//2
    d.ellipse([x,1,x+w-1,10],fill=hx("b87a1c")+(255,))
    if w>2: d.ellipse([x,1,x+w-2,9],fill=hx("ffcf4a")+(255,)); d.line([x+w//2-1,3,x+w//2-1,7],fill=hx("fff3b0")+(255,))
    return outline(im)
def heart(full):
    r=[".rr..rr.","rpprrrrr","rprrrrrR","rrrrrrrR",".rrrrrR.","..rrrR..","...rR..."]
    return bits(r if full else [l.replace("p","d").replace("R","D").replace("r","d") for l in r])
def bomb_icon(full):
    r=["....yo..","...W....",".bbbbb..","bccbbbB.","bcbbbbB.","bbbbbBB.",".bbbBB.."]
    return bits(r if full else [l.replace("y",".").replace("o",".").translate(str.maketrans("WbcB","dddD")) for l in r])
def bubble(t):  # escudo alrededor del grifo
    w,h=66,62; im=Image.new("RGBA",(w,h)); a=np.array(im)
    yy,xx=np.mgrid[:h,:w]; q=np.sqrt(((xx-(w-1)/2)/(w/2-1))**2+((yy-(h-1)/2)/(h/2-1))**2)
    an=np.arctan2(yy-h/2,xx-w/2); th=np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]
    ring=(q<1)&(q>.94); inner=(q<=.94)&(q>.72)&(th<(q-.72)*1.5)
    a[inner]=hx("7ac0ff")+(150,); a[ring]=hx("4a8cf0")+(255,)
    a[ring&(np.cos(an-(-2.2+t*math.pi/2))>.75)]=hx("e8ffff")+(255,)
    return Image.fromarray(a)
# ---------- letra propia de 5×7 ----------
FONT={"0":"0E1113151911 0E","1":"040C040404040E","2":"0E11010204081F","3":"1F02040201110E","4":"02060A121F0202","5":"1F101E0101110E","6":"0608101E11110E","7":"1F010204080808","8":"0E11110E11110E","9":"0E11110F01020C",":":"00040400040400",
"A":"0E11111F111111","B":"1E11111E11111E","C":"0E11101010110E","D":"1E11111111111E","E":"1F10101E10101F","F":"1F10101E101010","G":"0E11101713110F","H":"1111111F111111","I":"0E04040404040E","J":"0702020202120C","K":"11121418141211","L":"1010101010101F","M":"111B1515111111","N":"11191513111111","O":"0E11111111110E","P":"1E11111E101010","Q":"0E11111115120D","R":"1E11111E141211","S":"0F10100E01011E","T":"1F040404040404","U":"1111111111110E","V":"11111111110A04","W":"1111111515150A","X":"11110A040A1111","Y":"11110A04040404","Z":"1F01020408101F",
"!":"04040404040004","¡":"04000404040404","+":"0004041F040400","-":"0000001F000000",".":"00000000000C0C",",":"00000000000408","/":"01010204081010","%":"18190204081303"}
ACCENT={"Á":"A","É":"E","Í":"I","Ó":"O","Ú":"U","Ñ":"N"}
def glyph(ch):  # 7×9 con borde; con tilde, 7×12
    up=3 if ch in ACCENT else 0
    v=bytes.fromhex(FONT[ACCENT.get(ch,ch)]); m=np.zeros((9+up,7),bool)
    for y,b in enumerate(v):
        for x in range(5): m[y+1+up,x+1]=b>>(4-x)&1
    if ch=="Ñ": m[1,2:4]=True; m[1,5]=True
    elif up: m[1,4]=True; m[2,3]=True
    return edged(m)
def edged(m,fill=(255,255,255),out="141020"):
    h,w=m.shape; p=np.pad(m,1); e=np.zeros_like(m)
    for dy in(0,1,2):
        for dx in(0,1,2): e|=p[dy:dy+h,dx:dx+w]
    a=np.zeros((h,w,4),"uint8"); a[e]=hx(out)+(255,); a[m]=fill+(255,); return Image.fromarray(a)
# ---------- efectos de la tercera etapa ----------
def bank(im,right):  # al girar, el ala de dentro se recoge y se oscurece
    a=np.array(im if not right else im.transpose(Image.FLIP_LEFT_RIGHT)); o=a.copy(); o[:,:24]=0
    wing=Image.fromarray(a[:,:24]).resize((15,im.height),0); w=np.array(wing); w[...,:3]=(w[...,:3]*.8).astype("uint8"); o[:,9:24]=w
    o[:,36:]=0; far=np.array(Image.fromarray(a[:,36:]).resize((22,im.height),0)); far[...,:3]=np.minimum(255,far[...,:3]*1.1).astype("uint8"); o[:,36:58]=far
    r=Image.fromarray(o); return r.transpose(Image.FLIP_LEFT_RIGHT) if right else r
def needle(t):
    im=Image.new("RGBA",(7,14)); d=ImageDraw.Draw(im); d.ellipse([0,0,6,13],fill=hx("7a2a10")+(255,)); d.ellipse([1,1,5,12],fill=hx("ff8a20")+(255,)); d.line([3,3-t,3,10],fill=hx("fff2b0")+(255,)); return im
def big_orb(t):
    im=Image.new("RGBA",(13,13)); d=ImageDraw.Draw(im)
    for r,c in((6,"5a1048"),(5,"e02a8a"),(3+t%2,"ff8ac8"),(2,"fff0fa")): d.ellipse([6-r,6-r,6+r,6+r],fill=hx(c)+(255,))
    return im
def muzzle(t):
    return bits([["..y.y..",".ywwwy.","yywwwyy",".ylwly.","..yly.."],["...y...","..ywy..",".ywwwy.","..ywy..","...y..."]][t])
def spark(t):
    im=Image.new("RGBA",(13,13)); d=ImageDraw.Draw(im); r=(2,4,6,6)[t]; i=(0,0,2,5)[t]
    for k in range(8):
        an=k*math.pi/4; L=r if k%2==0 else r*.65
        if L>i: d.line([6+math.cos(an)*i,6+math.sin(an)*i,6+math.cos(an)*L,6+math.sin(an)*L],fill=hx(("fff8d8","ffe070","ffa030","e8502c")[t])+(255,))
    if t<2: d.ellipse([5-t,5-t,7+t,7+t],fill=hx("ffffff")+(255,))
    return im
def ring(t):  # onda de choque
    r=8+t*5.6; w=(5,6,6,6,5.5,5,4,3)[t]; n=int(r*2+4); c=(n-1)/2; yy,xx=np.mgrid[:n,:n]; q=np.hypot(xx-c,yy-c); a=np.zeros((n,n,4),"uint8")
    a[(q<r)&(q>r-w)]=hx("ffb040")+(255,); a[(q<r-.8)&(q>r-w*.7)]=hx("fff4d0")+(255,)
    th=np.tile(BAYER,(n//4+1,n//4+1))[:n,:n]; a[...,3]=np.where(th<1-t*.1,a[...,3],0); return Image.fromarray(a)
def plank(t): return outline(Image.fromarray(np.array(bits(["yooo","oYYY"]).crop((1,1,5,3)).resize((8,4),0)))).rotate(t*45,expand=True) if t%2==0 else bits(["yo....","ooY...",".ooY..","..ooY.","...YYY"])
def plume(t): return bits([["..pp","ppr.","r..."],["pp..",".rp.","..rr"]][t%2])
def flame(t):
    r=random.Random(t*9+1); im=Image.new("RGBA",(16,22)); d=ImageDraw.Draw(im)
    for c,w in(("5a1a24",6),("e8502c",5),("ffa030",3.4),("ffe890",1.8)):
        for i in range(5):
            y=17-i*(2.9 if w>3 else 2); z=w*(1-i/6.5); x=8+math.sin(i*1.5+t*math.pi/2)*i*.55; d.ellipse([x-z,y-z,x+z,y+z],fill=hx(c)+(255,))
    return im
def smoke(t):
    im=Image.new("RGBA",(18,18)); d=ImageDraw.Draw(im); r=3.5+t*1.5
    d.ellipse([9-r,9-r,9+r,9+r],fill=hx("2c2634")+(255,)); d.ellipse([8-r*.6,8-r*.7,8+r*.5,8+r*.4],fill=hx("5a5468")+(255,))
    a=np.array(im); th=np.tile(BAYER,(5,5))[:18,:18]; a[...,3]=np.where(th<1-t*.2,a[...,3],0); return Image.fromarray(a)
def hazard():  # franja de aviso: 128 de ancho, se repite cada 16
    yy,xx=np.mgrid[:12,:128]; m=((xx+yy)//8)%2==0; a=np.zeros((12,128,4),"uint8"); a[...]=hx("1c0c14")+(255,); a[m]=hx("e8282c")+(255,); a[m&(yy<4)]=hx("ff6a50")+(255,)
    a[0]=a[11]=hx("ffcf4a")+(255,); return Image.fromarray(a)
def scale2x(m):  # redondea las diagonales al doblar
    p=np.pad(m,1); u,d,l,r=p[:-2,1:-1],p[2:,1:-1],p[1:-1,:-2],p[1:-1,2:]; o=np.repeat(np.repeat(m,2,0),2,1)
    o[::2,::2]=np.where((l==u)&(l!=d)&(u!=r),l,m); o[::2,1::2]=np.where((u==r)&(u!=l)&(r!=d),r,m); o[1::2,::2]=np.where((d==l)&(d!=r)&(l!=u),l,m); o[1::2,1::2]=np.where((r==d)&(r!=u)&(d!=l),r,m); return o
def logo(text):  # letras grandes con degradado dorado, borde y volumen
    cols=[]
    for ch in text:
        v=bytes.fromhex(FONT[ch]); m=np.array([[b>>(4-x)&1 for x in range(5)] for b in v],bool)
        m=scale2x(scale2x(np.pad(m,1)))[4:-4,2:-2]; cols.append(m)
    m=np.concatenate(cols,1); m=np.pad(m,((5,9),(4,6))); h,w=m.shape
    def grow(a,n):
        for _ in range(n):
            p=np.pad(a,1); a=p[1:-1,1:-1]|p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]
        return a
    o=np.zeros((h,w,4),"uint8"); big=grow(m,2); deep=big.copy()
    for k in range(1,4): deep|=np.roll(np.roll(big,k,0),k//2,1)
    o[grow(deep,1)]=hx("141020")+(255,); o[deep]=hx("7a1c2c")+(255,); o[big]=hx("3a1420")+(255,)
    pal=["fff8d0","ffe88a","ffd454","ffb52c","f2882c","d85a24","b83a24"]; ys=np.where(m.any(1))[0]; y0,y1=ys[0],ys[-1]
    th=np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]; lv=np.clip((np.arange(h)[:,None]-y0)/(y1-y0+1)*6.2+th*.9,0,6).astype(int); o[m]=np.array([hx(c)+(255,) for c in pal],"uint8")[lv][m]
    top=m&~np.roll(m,1,0); o[top]=hx("ffffff")+(255,); return Image.fromarray(o)
