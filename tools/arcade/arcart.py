# Dibujos de Serpiente y Pila (arte propio). La letra, los corazones y los
# efectos comunes salen de tools/grifo/art.py. Los usa gen.py.
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "grifo"))
from art import *

def C(s,a=255): return hx(s)+(a,)
def dith(h,w): return np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]
def ramp(v,cols,th): # v 0..1
    k=len(cols)-.01; return np.array([hx(c) for c in cols])[np.clip(v*k+th-.5,0,k).astype(int)].astype("uint8")
# ================= SERPIENTE =================
FX,FY,CE,NX,NY=8,40,16,13,14
THEMES=[ # fuera del claro, damero claro y oscuro, briznas, piedra del muro
 (("173a2c","1f4d33","2a6239"),("3f7f3c","4b9142","59a24a","6ab254"),("37723a","41823e","4c9244","5aa34c"),("7cc45e","2f6635"),0),
 (("3a2a1c","553c26","6e4f30"),("b08a50","bf9a5c","cba868","d8b876"),("a27e48","b28c52","bf9a5c","caa868"),("e8d094","8a6a3a"),1),
 (("10203a","162c48","1e3a56"),("2c5a6a","346a76","3e7a82","4a8a8c"),("274f62","2f5e6e","386e7a","427c84"),("7ad0c0","1e4456"),2)]
def temple(theme=0):
    out,light,dark,blades,kind=THEMES[theme]
    n=noise(W,H,20,16,3)*.6+noise(W,H,50,38,5)*.4; th=dith(H,W)
    im=Image.fromarray(ramp((n-.2)*1.5,list(out),th)); d=ImageDraw.Draw(im); r=random.Random(4+theme)
    # claro: losas de hierba en damero, con juntas de piedra gastada
    yy,xx=np.mgrid[:H,:W]; a=np.array(im); f=(xx>=FX)&(xx<FX+NX*CE)&(yy>=FY)&(yy<FY+NY*CE)
    chk=(((xx-FX)//CE+(yy-FY)//CE)%2)==0
    g1=ramp((n-.2)*1.6,list(light),th); g2=ramp((n-.2)*1.6,list(dark),th)
    a[f&chk]=g1[f&chk]; a[f&~chk]=g2[f&~chk]; im=Image.fromarray(a); d=ImageDraw.Draw(im)
    for _ in range(46):
        x=FX+r.randrange(NX*CE-4);y=FY+r.randrange(NY*CE-4); c=r.choice(blades); d.point([(x,y),(x+1,y-1),(x+2,y)],fill=hx(c))
    for _ in range(13):
        x=FX+r.randrange(6,NX*CE-6);y=FY+r.randrange(6,NY*CE-6);c=r.choice(["ffe08a","ff9ab0","ffffff"])
        d.point([(x-1,y),(x+1,y),(x,y-1),(x,y+1)],fill=hx(c)); d.point((x,y),fill=hx("f2a62c"))
    a=np.array(im); cx,cy=FX+6.5*CE,FY+4.5*CE; q=np.hypot(xx-cx,yy-cy); ang=np.arctan2(yy-cy,xx-cx)
    tile=(q<25)&f; stone=ramp((n-.2)*1.5,["7d8a6a","98a27c","b4b88e"],th); a[tile]=stone[tile]
    for rr in(24.5,17,9): a[(np.abs(q-rr)<.9)]=hx("5b6a4c")
    a[tile&(q>17)&(q<24)&(np.abs(np.sin(ang*6))<.12)]=hx("5b6a4c"); star=(q<15)&(q<7+6*np.abs(np.cos(ang*2)))&(q>2); a[star]=hx("3aa08c"); a[(q<15)&(np.abs(q-(7+6*np.abs(np.cos(ang*2))))<1)]=hx("2a6a5a"); a[q<3]=hx("ffcf4a")
    im=Image.fromarray(a); d=ImageDraw.Draw(im)
    # muro de ruinas
    def brick(x,y,w,h,s):
        q=random.Random(s); base=q.choice([("8f93a8","b9bdd0","5b5e78"),("83889e","aab0c6","53566f"),("989a9c","c4c6c0","62646c")])
        d.rectangle([x,y,x+w-1,y+h-1],fill=hx("23253a")); d.rectangle([x,y,x+w-2,y+h-2],fill=hx(base[0])); d.line([x,y,x+w-2,y],fill=hx(base[1])); d.line([x,y,x,y+h-2],fill=hx(base[1])); d.line([x+1,y+h-2,x+w-2,y+h-2],fill=hx(base[2]))
        for _ in range(w//5): d.point((x+q.randrange(1,w-1),y+q.randrange(1,h-1)),fill=hx(base[2]))
        if q.random()<.45:
            for i in range(q.randrange(3,7)): d.line([x+i+1,y,x+i+1,y+q.randrange(1,h-2)],fill=hx(q.choice(["3f8a3e","63b04e"])))
    x0,y0,x1,y1=FX-8,FY-10,FX+NX*CE,FY+NY*CE
    d.rectangle([FX,FY,x1-1,FY+3],fill=hx(out[2])); d.rectangle([FX,FY,FX+2,y1-1],fill=hx(out[2]))
    for i,x in enumerate(range(0,W,16)): brick(x,y0,16,10,i); brick(x-8*(i%2),y1,16,8,i+40)
    for i,y in enumerate(range(FY,y1,14)): brick(0,y,8,14,i+80); brick(x1,y,8,14,i+120)
    # entrada de abajo, entre dos sillares
    x=FX+6*CE; d.rectangle([x-4,y1-1,x+19,y1+8],fill=hx("23253a")); d.rectangle([x-3,y1,x-1,y1+7],fill=hx("b9bdd0")); d.rectangle([x+16,y1,x+18,y1+7],fill=hx("b9bdd0")); d.rectangle([x,y1,x+15,y1+8],fill=hx("141020"))
    im=im.convert("RGBA")
    for x,y,q in((-9,-8,9),(206,-6,10),(-8,270,9),(208,272,8)): im.paste(tree(q),(x,y),tree(q))
    im.alpha_composite(Image.new("RGBA",(W,30),C("0e1a18",150)),(0,0)); im.alpha_composite(Image.new("RGBA",(W,16),C("0e1a18",150)),(0,272))
    return im
def tree(r):
    im=Image.new("RGBA",(2*r+6,2*r+6)); d=ImageDraw.Draw(im); x=y=r+1
    d.ellipse([x-r+3,y-r+4,x+r+3,y+r+4],fill=C("122a20",150)); d.ellipse([x-r,y-r,x+r,y+r],fill=C("14301f")); d.ellipse([x-r+1,y-r+1,x+r-1,y+r-1],fill=C("25663a")); d.ellipse([x-r+1,y-r+1,x+r-3,y+r-3],fill=C("37874a")); d.ellipse([x-r+2,y-r+2,x,y],fill=C("62b25a")); d.point([(x-r+3,y-r+3),(x+1,y+1)],fill=C("a4d878")); return im
def pond(t):  # 3×2 casillas
    im=Image.new("RGBA",(48,32)); a=np.array(im); n=noise(48,32,5,4,7); yy,xx=np.mgrid[:32,:48]; w1=np.hypot((xx-23.5)/1.5,yy-15.5)+(n-.5)*4
    for r,c in((15.5,"c9a866"),(13.8,"8a7a44"),(12.6,"bfe6ee")): a[w1<r]=C(c)
    wat=ramp(np.clip((12-w1)/14+.1,0,1),["4a9ac8","2a72b4","1d5596"],dith(32,48)); k=w1<11.3; a[k,:3]=wat[k]; a[k,3]=255
    im=Image.fromarray(a); d=ImageDraw.Draw(im)
    for X,Y in((12,10),(28,21),(20,16),(32,11)): d.line([X+t,Y,X+4+t,Y],fill=C("9ad0ee"))
    for X,Y,c in((14,21,"ff9ab0"),(34,16,"ffffff")): d.ellipse([X-4,Y-2,X+4,Y+2],fill=C("2c7a3c")); d.line([X-3,Y-1,X+2,Y-1],fill=C("62b25a")); d.ellipse([X-1,Y-3,X+1,Y-1],fill=C(c))
    return im
def gate(k):  # k 0 cerrada … 3 abierta
    im=Image.new("RGBA",(38,19)); d=ImageDraw.Draw(im); d.rectangle([0,0,37,18],fill=C("23253a")); d.rectangle([1,1,36,17],fill=C("8f93a8")); d.line([1,1,36,1],fill=C("d8dce8")); d.rectangle([6,5,31,18],fill=C("141020"))
    up=(0,4,8,11)[k]
    for i in range(6,31,4): d.line([i+1,5,i+1,17-up],fill=C("b87a1c")); d.line([i,5,i,17-up],fill=C("ffcf4a"))
    for x in(2,33): d.rectangle([x,6,x+2,10],fill=C("3ad0b0" if k<3 else "ffe070"))
    return im
def lintel(): return gate(0).crop((0,0,38,5))
def arrow(): return bits(["...ww...","..wyyw..",".wyyyyw.","wyyyyyyw","wwwyywww","..wyyw..","..wyyw..","..wwww.."])
def shard(t): return bits([["oy","oo"],["y.","oY"]][t%2])
def scale(t): return bits([["ol","oo"],[".o","oy"]][t%2])
def star(t): return bits([["..y..",".yly.","yllly",".yly.","..y.."],["y...y",".yly.",".lyl.",".yly.","y...y"]][t%2])
def icon(on):
    a=apple(); im=a if on else Image.fromarray(np.where(np.array(a)[...,3:]>0,np.array([[C("3a4a48")]],"uint8"),0).astype("uint8")); return im.resize((8,9),0)
def shaded(im): o=Image.new("RGBA",(im.width+2,im.height+2)); o.paste(spot(),(0,im.height-3)); o.alpha_composite(im,(0,0)); return o
def spot(): im=Image.new("RGBA",(12,5)); ImageDraw.Draw(im).ellipse([0,0,11,4],fill=C("0c2416",130)); return im
def rock():
    im=Image.new("RGBA",(18,20)); d=ImageDraw.Draw(im); d.ellipse([2,11,17,19],fill=C("12301c",130))
    d.polygon([(1,13),(2,6),(6,2),(11,1),(15,5),(16,13),(13,16),(4,16)],fill=C("23253a")); d.polygon([(2,12),(3,6),(7,3),(11,2),(14,6),(15,12),(12,15),(5,15)],fill=C("7c8098")); d.polygon([(3,10),(4,6),(7,3),(11,3),(12,6),(7,8)],fill=C("aeb4c8")); d.line([5,5,8,4],fill=C("e0e4f0")); d.line([10,9,12,13],fill=C("555a74")); d.line([3,13,7,14],fill=C("4f9a46")); d.line([4,12,6,13],fill=C("7cc45e")); return im
def column(broken):
    im=Image.new("RGBA",(20,30)); d=ImageDraw.Draw(im); d.ellipse([4,21,19,29],fill=C("12301c",140)); top=12 if broken else 2
    d.rectangle([3,21,14,26],fill=C("23253a")); d.rectangle([3,21,13,25],fill=C("8f93a8")); d.line([3,21,13,21],fill=C("d8dce8"))
    d.rectangle([4,top+3,13,21],fill=C("23253a")); d.rectangle([5,top+3,12,21],fill=C("9ca2b8")); d.line([6,top+3,6,20],fill=C("dfe3ee")); d.line([9,top+3,9,20],fill=C("747a94")); d.line([12,top+3,12,20],fill=C("5b5e78"))
    if broken: d.polygon([(4,16),(6,11),(8,14),(11,10),(13,15)],fill=C("c4c8d8"))
    else: d.rectangle([2,2,15,6],fill=C("23253a")); d.rectangle([3,2,14,5],fill=C("b9bdd0")); d.line([3,2,14,2],fill=C("ffffff"))
    for i in range(4): d.line([5+i,18-i*(0 if broken else 3),5+i,20],fill=C("4f9a46"))
    d.point([(5,16),(7,18),(6,14 if broken else 9)],fill=C("8ad468")); return im
def mush(): return bits(["..rrrr..",".rwrrwr.","rrrrrrrR","rwrrrwRR",".RRRRRR.","..WwwW..","..WwwW.."])
def jar():
    return bits(["..yYYY..","...kk...","..oooo..",".oyoooY.","oyooooYY","ooookkYY","okkooooY","oyooooYY",".ooooYY.","..YYYY.."])
def apple(): return bits(["....kg..","...kgg..",".rrkrrr.","rpprrrrr","rprrrrrR","rrrrrrrR","rrrrrrRR",".rrrrRR.","..RR.R.."])
def golden(): return bits(["....gk...","...gk....","..ylyy...",".ylwyyy..",".ylyyyY..","yylyyyYY.","ylyyyyyYY","yyyyyyYYY",".yyyyYYY.","..YYYYY.."])
def pepper(): return bits(["......gk.","....ggk..","..rrrrg..",".rpprrr..","rpprrrR..","rprrrR...","rrrrR....",".rrR.....","..R......"])
# El cuerpo: un dibujo por casilla, según por dónde entra, por dónde sale y
# cuánto ha avanzado la cabeza (16 pasos de un píxel). Así se desliza sin juntas.
SIDES=[(0,-1),(1,0),(0,1),(-1,0)]                                  # arriba, derecha, abajo, izquierda
TURNS=[(a,b) for a in range(4) for b in range(4) if (a+2)%4!=b]    # 12 parejas entra-sale
def track(a,b,u):  # punto del camino en la casilla (centro 0,0) y hacia dónde va
    (ax,ay),(bx,by)=SIDES[a],SIDES[b]
    if u<=0: return ax*(u*16-8),ay*(u*16-8),ax,ay
    if u>=1: return bx*(u*16-8),by*(u*16-8),bx,by
    if a==b: return ax*(u*16-8),ay*(u*16-8),ax,ay
    k=1-u; return -ax*8*k*k+bx*8*u*u,-ay*8*k*k+by*8*u*u,ax*k+bx*u,ay*k+by*u
def body(kind,turn,phase):  # kind 0 cuerpo, 1 cuello (hasta la cabeza), 2 a 4 cola (2 la punta)
    a,b=TURNS[turn]; h=phase/16; P=[]
    for i in range(-14,31):
        u=i/16; r=6.3
        if kind==1 and u>h+.01: continue
        if kind>1:
            q=kind-2+u-h-3/16  # la punta redonda no pisa la casilla de atrás
            if q<0: continue
            r=1.5+4.8*min(1,q/2)**.75
        P.append((u,r)+track(a,b,u))
    im=Image.new("RGBA",(16,16)); d=ImageDraw.Draw(im)
    def dot(x,y,l,t,r,b,c): d.ellipse([7.5+x-l,7.5+y-t,7.5+x+r,7.5+y+b],fill=C(c))
    for u,r,x,y,_,_ in P: dot(x,y,r+1,r+1,r+1,r+1,"10203a")
    for u,r,x,y,_,_ in P: dot(x,y,r,r,r,r,"1c6a74")
    for u,r,x,y,_,_ in P: dot(x,y,r-.6,r,r-1.4,r-1.8,"2fae9a")
    for u,r,x,y,_,_ in P:
        if r>2.4: dot(x,y,r*.62,r*.72,r*.35,r*.2,"6fe0b0")
    for u,r,x,y,dx,dy in P:
        k=round((u-h)*16)%16
        if r>2.6 and k in(0,3):
            m=math.hypot(dx,dy) or 1; nx,ny=-dy/m,dx/m; w=r*(.95 if k==0 else .55); d.line([7.5+x-nx*w,7.5+y-ny*w,7.5+x+nx*w,7.5+y+ny*w],fill=C("f2882c" if k==0 else "ffcf4a"),width=2 if k==0 else 1)
    return im
def snakehead(side,mood):  # mood 0 normal, 1 lengua, 2 boca abierta, 3 aturdida
    im=Image.new("RGBA",(36,36)); d=ImageDraw.Draw(im); x=y=17.5; ux,uy=SIDES[side]; nx,ny=-uy,ux
    def el(cx,cy,r,c): d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=C(c))
    if mood==1:
        ex,ey=x+ux*14,y+uy*14; d.line([x+ux*9,y+uy*9,ex,ey],fill=C("e8384a"))
        for k in(-1,1): d.line([ex,ey,ex+ux*3+nx*k*2.4,ey+uy*3+ny*k*2.4],fill=C("e8384a"))
    jaw=[(0,5.6)] if mood!=2 else [(-3.2,3.6),(3.2,3.6)]
    for o,c in((1.2,"10203a"),(0,"1c6a74")):
        el(x,y,7.4+o,c)
        for s,r in jaw: el(x+ux*4.5+nx*s,y+uy*4.5+ny*s,r+o,c)
    if mood==2: el(x+ux*7,y+uy*7,2.6,"7a1c2c"); el(x+ux*7.6,y+uy*7.6,1.4,"e8384a")
    el(x-.7,y-1,6.4,"2fae9a")
    for s,r in jaw: el(x+ux*4.2+nx*s-.6,y+uy*4.2+ny*s-.9,r-.9,"2fae9a")
    el(x-ux-1.6,y-uy-2.2,3,"6fe0b0")
    for k in(-1,1):
        cx,cy=x+ux*2.2+nx*k*4.6,y+uy*2.2+ny*k*4.6; el(cx,cy,2.9,"10203a"); el(cx,cy,2.1,"fff3b0")
        if mood==3:
            d.line([cx-1.5,cy-1.5,cx+1.5,cy+1.5],fill=C("141020")); d.line([cx-1.5,cy+1.5,cx+1.5,cy-1.5],fill=C("141020"))
        else: d.point([(round(cx+ux*.9),round(cy+uy*.9)),(round(cx),round(cy))],fill=C("141020"))
        if mood!=2: d.point((round(x+ux*9+nx*k*1.8),round(y+uy*9+ny*k*1.8)),fill=C("10203a"))
    return im.crop((1,1,35,35))
# ================= PILA =================
CS=14; BX,BY,BNX,BNY=10,40,9,16
MAT={"r":("7a1430","d8304a","ff7a80","ffd0d0"),"b":("1c2c7a","3a6ad8","7ab4ff","e0f4ff"),"g":("7a4a10","e0a02c","ffd862","fff8d0"),"e":("10503a","28a064","72e090","e0ffe0"),"v":("3e1c6a","8a48c8","c890f4","f4e4ff"),"w":("4a2a1a","a8683a","d89a5a","f4d09a"),"s":("34384e","7c829c","b4bcd0","eef2fa")}
def block(m,t=0):
    o,a,l,h=MAT[m]; im=Image.new("RGBA",(CS,CS),C(o)); d=ImageDraw.Draw(im); d.rectangle([1,1,12,12],fill=C(a)); d.line([1,1,12,1],fill=C(l)); d.line([1,1,1,12],fill=C(l))
    dk=tuple(int(v*.72) for v in hx(a))+(255,); d.line([2,12,12,12],fill=dk); d.line([12,2,12,12],fill=dk)
    if m=="w":
        for y in(4,8): d.line([2,y,11,y],fill=C(o))
        d.line([3,11,10,2],fill=C(l)); d.line([4,11,11,2],fill=dk)
        for p in((2,2),(11,2),(2,11),(11,11)): d.point(p,fill=C("ffe9a0"))
    elif m=="s":
        d.line([4,3,6,6,5,9],fill=C(o)); d.point([(9,4),(10,9),(3,10),(8,11)],fill=C(o)); d.point([(3,3),(9,7)],fill=C(h))
    elif m=="g":
        for x,y in((3,4),(8,3),(6,8),(9,9),(3,9)): d.rectangle([x,y,x+1,y+1],fill=C(h)); d.point((x+2,y+2),fill=dk)
    else:
        d.polygon([(4,2),(9,2),(11,4),(11,9),(9,11),(4,11),(2,9),(2,4)],fill=dk); d.polygon([(4,2),(9,2),(8,4),(5,4)],fill=C(h)); d.polygon([(2,4),(4,2),(5,4),(4,5),(4,8),(2,9)],fill=C(l)); d.rectangle([5,5,8,8],fill=C(l)); d.polygon([(5,8),(8,8),(8,5)],fill=C(a)); d.point([(5,5),(6,5),(5,6)],fill=C(h)); d.line([9,5,9,8],fill=C(a)); d.line([5,9,8,9],fill=C(a))
    return im
def tnt(t):
    im=Image.new("RGBA",(CS,CS)); d=ImageDraw.Draw(im)
    for i in range(3): x=1+i*4; d.rectangle([x,3,x+3,13],fill=C("7a1420")); d.rectangle([x,3,x+2,13],fill=C("e8384a")); d.line([x,3,x,12],fill=C("ff9a90"))
    d.rectangle([1,7,12,9],fill=C("343850")); d.line([1,7,12,7],fill=C("9aa4c0")); d.line([7,3,8,1],fill=C("d8dce8")); d.point([(8,0),(9,1)] if t%2 else [(9,0),(8,1),(10,1)],fill=C("ffe070")); return im
def mine():
    n=noise(W,H,7,9,11)*.5+noise(W,H,18,24,12)*.3+noise(W,H,48,60,13)*.2; th=dith(H,W); yy,xx=np.mgrid[:H,:W]
    lx=[(178,92),(20,20)]; g=np.zeros((H,W))
    for x,y in lx: g+=np.clip(1-np.hypot(xx-x,(yy-y)*.9)/110,0,1)*.55
    im=Image.fromarray(ramp(np.clip((n-.3)*1.3+g*.9-.05,0,1),["1c1630","2b2242","3f3156","5a4464","805c6a","b0806c"],th)); d=ImageDraw.Draw(im); r=random.Random(8)
    for _ in range(34):
        x=r.randrange(W);y=r.randrange(H); c=r.choice(["4a3a5a","6a5068"]); d.line([x,y,x+r.randrange(3,9),y+r.randrange(-2,3)],fill=hx(c))
    for _ in range(9): # vetas de cristal
        x,y=((152,222),(162,226),(206,214),(214,219),(152,48),(146,120),(196,222),(148,206),(208,234))[_];m="evbvbeebv"[_]; o,a,l,h=MAT[m]
        d.polygon([(x,y),(x+3,y-7),(x+6,y)],fill=hx(o)); d.polygon([(x+1,y),(x+3,y-6),(x+4,y)],fill=hx(l)); d.polygon([(x+4,y),(x+7,y-4),(x+9,y)],fill=hx(a))
    im=im.convert("RGBA"); d=ImageDraw.Draw(im)
    def beam(x0,y0,x1,y1):
        d.rectangle([x0,y0,x1,y1],fill=C("2a1a1c")); d.rectangle([x0+1,y0+1,x1-1,y1-1],fill=C("7a4a2c")); v=x1-x0<y1-y0
        if v: d.line([x0+1,y0+1,x0+1,y1-1],fill=C("b87a48")); d.line([x1-1,y0+1,x1-1,y1-1],fill=C("52301e")); [d.line([x0+3,y,x0+3,y+6],fill=C("52301e")) for y in range(y0+6,y1-8,17)]
        else: d.line([x0+1,y0+1,x1-1,y0+1],fill=C("b87a48")); d.line([x0+1,y1-1,x1-1,y1-1],fill=C("52301e")); [d.line([x,y0+4,x+8,y0+4],fill=C("52301e")) for x in range(x0+6,x1-10,21)]
    beam(0,30,W-1,39); beam(1,38,9,H-9); beam(BX+BNX*CS,38,BX+BNX*CS+8,H-9); beam(0,BY+BNY*CS,BX+BNX*CS+8,BY+BNY*CS+8)
    for x in(5,140): d.rectangle([x-3,32,x+3,37],fill=C("343850")); d.rectangle([x-2,33,x+2,36],fill=C("9aa4c0")); d.point((x,34),fill=C("ffffff"))
    d.rectangle([BX,BY,BX+BNX*CS-1,BY+BNY*CS-1],fill=C("0d0a18"))
    for y in range(BNY):
        for x in range(BNX):
            if (x+y)%2: d.rectangle([BX+x*CS,BY+y*CS,BX+x*CS+CS-1,BY+y*CS+CS-1],fill=C("141024"))
    d.rectangle([146,262,W,H],fill=C("2a2030"))
    for x in range(146,W,9): d.rectangle([x,272,x+5,278],fill=C("52301e")); d.line([x,272,x+5,272],fill=C("8a5a34"))
    d.line([146,270,W,270],fill=C("d8dce8")); d.line([146,271,W,271],fill=C("585e78"))
    for y,h in((54,64),(134,32)): d.rectangle([160,y,216,y+h],fill=C("2a1a1c")); d.rectangle([161,y+1,215,y+h-1],fill=C("a8683a")); d.line([161,y+1,215,y+1],fill=C("d89a5a")); d.rectangle([163,y+3,213,y+h-3],fill=C("0d0a18"))
    im.alpha_composite(Image.new("RGBA",(W,29),C("0c0a16",170)),(0,0))
    return im
def lantern(t):
    im=Image.new("RGBA",(16,24)); d=ImageDraw.Draw(im); d.line([8,0,8,6],fill=C("585e78")); d.rectangle([4,6,12,8],fill=C("343850")); d.rectangle([5,9,11,17],fill=C("ffb040")); d.rectangle([6+t%2,10,10,16],fill=C("fff2b0")); d.rectangle([4,18,12,20],fill=C("343850")); d.line([4,9,4,17],fill=C("585e78")); d.line([12,9,12,17],fill=C("585e78")); return outline(im)
def goblin(t,mood):  # mood 0 tranquilo, 1 contento, 2 asustado
    joy=mood==1
    s=Sp(40,40); k=t%2
    s.poly("4d7a30",[(13,13),(1,7),(4,13),(13,18)]); s.poly("78b83c",[(13,13),(3,8),(6,13),(13,16)]); s.px("e88a90",(7,11),(8,12))
    s.ell("4d7a30",[11,8,28,25]); s.ell("78b83c",[11,7,28,23]); s.ell("a2d860",[13,9,20,15])
    s.ell("fff8d0",[13,13,18,18]); s.px("e8384a",(16,15),(16,16),(15,15),(15,16)); s.px("141020",(16,16))
    s.poly("5f9a34",[(18,16),(18,21),(20,22),(20,16)])
    if joy: s.poly("5a1a24",[(14,20),(17,25),(20,25),(20,20)]); s.px("ffffff",(15,20),(17,20),(19,20))
    elif mood==2: s.ell("5a1a24",[16,20+k,23,23+k]); s.px("a8e0ff",(11,11+k),(11,12+k),(10,13+k))
    else: s.line("2a4420",[(15,22),(20,22)]); s.px("ffffff",(16,21))
    s.poly("b87a1c",[(10,9),(12,3),(17,0),(20,0),(20,9)]); s.poly("ffcf4a",[(11,8),(13,3),(17,1),(20,1),(20,7)]); s.line("b87a1c",[(9,9),(20,9)]); s.ell("fff8d8",[17,2,22,7])
    s.poly("3a5a9a",[(13,25),(11,37),(20,37),(20,25)]); s.poly("5a86cc",[(14,25),(13,32),(20,32),(20,25)]); s.px("ffcf4a",(15,27))
    if joy: s.poly("78b83c",[(13,27),(5,18-k),(8,17-k),(15,25)])
    elif mood==2: s.poly("78b83c",[(13,28),(7,24),(10,18),(13,19),(11,24),(15,27)])
    else: s.poly("78b83c",[(13,26),(8,33+k),(10,35+k),(15,30)])
    s.d.rectangle([12,36,17,39],fill=C("3a2420")); return finish(s)
def cart(full):
    im=Image.new("RGBA",(38,26)); d=ImageDraw.Draw(im); r=random.Random(3)
    for i in range(full):
        m=r.choice("rbgev"); x=5+(i*7)%25+r.randrange(3); y=9-(i//4)*4-r.randrange(2); o,a,l,h=MAT[m]; d.polygon([(x,y+3),(x+3,y-1),(x+6,y+3),(x+3,y+8)],fill=C(o)); d.polygon([(x+1,y+3),(x+3,y),(x+5,y+3),(x+3,y+6)],fill=C(a)); d.line([x+2,y+2,x+3,y+1],fill=C(h))
    d.polygon([(1,8),(36,8),(32,21),(5,21)],fill=C("343850")); d.polygon([(3,10),(34,10),(31,19),(7,19)],fill=C("6a7088")); d.line([1,8,36,8],fill=C("d8dce8")); d.line([4,12,33,12],fill=C("9aa4c0"))
    for x in(8,19,30): d.point((x,15),fill=C("e0e4f0"))
    for x in(10,27): d.ellipse([x-4,17,x+4,25],fill=C("1a1020")); d.ellipse([x-3,18,x+3,24],fill=C("7a4a2c")); d.point((x,21),fill=C("ffcf4a"))
    return outline(im)
BL={k:block(k) for k in MAT}
def mini(im): return Image.fromarray(np.array(im)[[0,1,2,4,6,8,10,12,13]][:,[0,1,2,4,6,8,10,12,13]])
def bit(m): im=Image.new("RGBA",(3,3),C(MAT[m][2])); d=ImageDraw.Draw(im); d.line([0,2,2,2],fill=C(MAT[m][0])); d.line([2,0,2,2],fill=C(MAT[m][0])); d.point((0,0),fill=C(MAT[m][3])); return im
def dust(t): r=3-t; im=Image.new("RGBA",(7,7)); ImageDraw.Draw(im).ellipse([3-r,3-r,3+r,3+r],fill=C("b0a0a8",170-t*40)); return im
def ghost(): im=Image.new("RGBA",(CS,CS),C("ffffff",46)); ImageDraw.Draw(im).rectangle([0,0,CS-1,CS-1],outline=C("ffffff",170)); return im
