import sys,math,random
sys.path.insert(0,sys.argv[1])
from art import *
OUT=sys.argv[2]
FULL=(255,)
def C(s,a=255): return hx(s)+(a,)
def put(b,im,x,y): b.paste(im,(int(x),int(y)),im)
def text(b,s,x,y,col="ffffff",al=0,z=1):
    w=sum(6 for _ in s)*z; x=int(x-w*al)
    for ch in s:
        if ch in FONT or ch in ACCENT:
            g=glyph(ch); a=np.array(g); m=(a[...,0]==255)&(a[...,3]>0); a[m]=C(col); g=Image.fromarray(a)
            if z>1: g=g.resize((g.width*z,g.height*z),0)
            b.alpha_composite(g,(max(0,x-1),max(0,y-1-(3*z if ch in ACCENT else 0))))
        x+=6*z
def dith(h,w): return np.tile(BAYER,(h//4+1,w//4+1))[:h,:w]
def ramp(v,cols,th): # v 0..1
    k=len(cols)-.01; return np.array([hx(c) for c in cols])[np.clip(v*k+th-.5,0,k).astype(int)].astype("uint8")
# ================= SERPIENTE =================
FX,FY,CE,NX,NY=8,40,16,13,14
def temple():
    n=noise(W,H,20,16,3)*.6+noise(W,H,50,38,5)*.4; th=dith(H,W)
    im=Image.fromarray(ramp((n-.2)*1.5,["173a2c","1f4d33","2a6239"],th)); d=ImageDraw.Draw(im); r=random.Random(4)
    # claro: losas de hierba en damero, con juntas de piedra gastada
    yy,xx=np.mgrid[:H,:W]; a=np.array(im); f=(xx>=FX)&(xx<FX+NX*CE)&(yy>=FY)&(yy<FY+NY*CE)
    chk=(((xx-FX)//CE+(yy-FY)//CE)%2)==0
    g1=ramp((n-.2)*1.6,["3f7f3c","4b9142","59a24a","6ab254"],th); g2=ramp((n-.2)*1.6,["37723a","41823e","4c9244","5aa34c"],th)
    a[f&chk]=g1[f&chk]; a[f&~chk]=g2[f&~chk]; im=Image.fromarray(a); d=ImageDraw.Draw(im)
    for _ in range(46):
        x=FX+r.randrange(NX*CE-4);y=FY+r.randrange(NY*CE-4); c=r.choice(["7cc45e","2f6635"]); d.point([(x,y),(x+1,y-1),(x+2,y)],fill=hx(c))
    for _ in range(13):
        x=FX+r.randrange(6,NX*CE-6);y=FY+r.randrange(6,NY*CE-6);c=r.choice(["ffe08a","ff9ab0","ffffff"])
        d.point([(x-1,y),(x+1,y),(x,y-1),(x,y+1)],fill=hx(c)); d.point((x,y),fill=hx("f2a62c"))
    a=np.array(im); cx,cy=FX+6.5*CE,FY+4.5*CE; q=np.hypot(xx-cx,yy-cy); ang=np.arctan2(yy-cy,xx-cx)
    tile=(q<25)&f; stone=ramp((n-.2)*1.5,["7d8a6a","98a27c","b4b88e"],th); a[tile]=stone[tile]
    for rr in(24.5,17,9): a[(np.abs(q-rr)<.9)]=hx("5b6a4c")
    a[tile&(q>17)&(q<24)&(np.abs(np.sin(ang*6))<.12)]=hx("5b6a4c"); star=(q<15)&(q<7+6*np.abs(np.cos(ang*2)))&(q>2); a[star]=hx("3aa08c"); a[(q<15)&(np.abs(q-(7+6*np.abs(np.cos(ang*2))))<1)]=hx("2a6a5a"); a[q<3]=hx("ffcf4a")
    px,py=FX+10.9*CE,FY+12*CE-2; w1=np.hypot((xx-px)/1.35,yy-py)+(n-.5)*9
    a[(w1<19)&f]=hx("c9a866"); a[(w1<17)&f]=hx("8a7a44"); a[(w1<15.5)&f]=hx("bfe6ee"); wat=ramp(np.clip((14-w1)/16+.1,0,1),["4a9ac8","2a72b4","1d5596"],th); m=(w1<14)&f; a[m]=wat[m]
    im=Image.fromarray(a); d=ImageDraw.Draw(im)
    for X,Y in((px-9,py-3),(px+5,py+4),(px-2,py+1),(px+9,py-5)): d.line([X,Y,X+5,Y],fill=hx("9ad0ee"))
    for X,Y,c in((px-12,py+6,"ff9ab0"),(px+12,py+1,"ffffff")): d.ellipse([X-4,Y-2,X+4,Y+2],fill=hx("2c7a3c")); d.line([X-3,Y-1,X+2,Y-1],fill=hx("62b25a")); d.ellipse([X-1,Y-3,X+1,Y-1],fill=hx(c))
    # muro de ruinas
    def brick(x,y,w,h,s):
        q=random.Random(s); base=q.choice([("8f93a8","b9bdd0","5b5e78"),("83889e","aab0c6","53566f"),("989a9c","c4c6c0","62646c")])
        d.rectangle([x,y,x+w-1,y+h-1],fill=hx("23253a")); d.rectangle([x,y,x+w-2,y+h-2],fill=hx(base[0])); d.line([x,y,x+w-2,y],fill=hx(base[1])); d.line([x,y,x,y+h-2],fill=hx(base[1])); d.line([x+1,y+h-2,x+w-2,y+h-2],fill=hx(base[2]))
        for _ in range(w//5): d.point((x+q.randrange(1,w-1),y+q.randrange(1,h-1)),fill=hx(base[2]))
        if q.random()<.45:
            for i in range(q.randrange(3,7)): d.line([x+i+1,y,x+i+1,y+q.randrange(1,h-2)],fill=hx(q.choice(["3f8a3e","63b04e"])))
    x0,y0,x1,y1=FX-8,FY-10,FX+NX*CE,FY+NY*CE
    d.rectangle([FX,FY,x1-1,FY+3],fill=hx("2a5a34")); d.rectangle([FX,FY,FX+2,y1-1],fill=hx("2a5a34"))
    for i,x in enumerate(range(0,W,16)): brick(x,y0,16,10,i); brick(x-8*(i%2),y1,16,8,i+40)
    for i,y in enumerate(range(FY,y1,14)): brick(0,y,8,14,i+80); brick(x1,y,8,14,i+120)
    return im.convert("RGBA")
def tree(r):
    im=Image.new("RGBA",(2*r+6,2*r+6)); d=ImageDraw.Draw(im); x=y=r+1
    d.ellipse([x-r+3,y-r+4,x+r+3,y+r+4],fill=C("122a20",150)); d.ellipse([x-r,y-r,x+r,y+r],fill=C("14301f")); d.ellipse([x-r+1,y-r+1,x+r-1,y+r-1],fill=C("25663a")); d.ellipse([x-r+1,y-r+1,x+r-3,y+r-3],fill=C("37874a")); d.ellipse([x-r+2,y-r+2,x,y],fill=C("62b25a")); d.point([(x-r+3,y-r+3),(x+1,y+1)],fill=C("a4d878")); return im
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
def route():
    pts=[(1,1),(6,1),(6,4),(10,4),(10,1),(11,1),(11,9),(8,9),(8,12),(3,12),(3,8),(5,8),(5,6),(1,6)]
    cells=[]
    for (ax,ay),(bx,by) in zip(pts,pts[1:]+pts[:1]):
        sx=(bx>ax)-(bx<ax); sy=(by>ay)-(by<ay)
        while (ax,ay)!=(bx,by): cells.append((ax,ay)); ax+=sx; ay+=sy
    return cells
RT=route()
def pos(s): # s en casillas
    i=int(math.floor(s)); f=s-i; a=RT[i%len(RT)]; b=RT[(i+1)%len(RT)]; p=RT[(i-1)%len(RT)]
    def c(q): return (FX+q[0]*CE+8,FY+q[1]*CE+8)
    A,B,P=c(a),c(b),c(p)
    # curva suave: del centro del lado de entrada al de salida
    en=((A[0]+P[0])/2,(A[1]+P[1])/2); ex=((A[0]+B[0])/2,(A[1]+B[1])/2)
    x=(1-f)**2*en[0]+2*f*(1-f)*A[0]+f*f*ex[0]; y=(1-f)**2*en[1]+2*f*(1-f)*A[1]+f*f*ex[1]
    dx=2*(1-f)*(A[0]-en[0])+2*f*(ex[0]-A[0]); dy=2*(1-f)*(A[1]-en[1])+2*f*(ex[1]-A[1]); return x,y,dx,dy
def snake(b,s,L,t):
    d=ImageDraw.Draw(b,"RGBA"); q=.25; n=int(L/q); P=[]
    for i in range(n+1):
        u=i/n; x,y,dx,dy=pos(s-i*q); r=6.3 if u<.72 else max(1.6,6.3*(1-(u-.72)/.28)**.8+1.0); P.append((x,y,r,i,dx,dy))
    sh=Image.new("RGBA",b.size); e=ImageDraw.Draw(sh)
    for x,y,r,i,_,_ in P: e.ellipse([x-r+3,y-r+5,x+r+3,y+r+5],fill=C("0c2416",120))
    b.alpha_composite(sh); d=ImageDraw.Draw(b)
    for x,y,r,i,_,_ in P: d.ellipse([x-r-1,y-r-1,x+r+1,y+r+1],fill=C("10203a"))
    for x,y,r,i,_,_ in P[::-1]: d.ellipse([x-r,y-r,x+r,y+r],fill=C("1c6a74"))
    for x,y,r,i,_,_ in P[::-1]: d.ellipse([x-r+.6,y-r,x+r-1.4,y+r-1.8],fill=C("2fae9a"))
    for x,y,r,i,_,_ in P[::-1]:
        if r>2.4: d.ellipse([x-r*.62,y-r*.72,x+r*.35,y+r*.2],fill=C("6fe0b0"))
    off=s/ .25
    for x,y,r,i,dx,dy in P[::-1]:
        k=i%8
        if 6<i and r>2.6:
            m=math.hypot(dx,dy) or 1; nx,ny=-dy/m,dx/m
            if k in(0,1): 
                w=r*(.95 if k==0 else .6); d.line([x-nx*w,y-ny*w,x+nx*w,y+ny*w],fill=C("f2882c" if k==0 else "ffcf4a"),width=2)
    # cabeza
    x,y,dx,dy=pos(s+.18); m=math.hypot(dx,dy) or 1; ux,uy=dx/m,dy/m; nx,ny=-uy,ux
    if int(t)%16<7:
        tx,ty=x+ux*9,y+uy*9; ex,ey=x+ux*14,y+uy*14; d.line([tx,ty,ex,ey],fill=C("e8384a"),width=1)
        for k in(-1,1): d.line([ex,ey,ex+ux*3+nx*k*2.4,ey+uy*3+ny*k*2.4],fill=C("e8384a"))
    def el(cx,cy,r,c): d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=C(c))
    for o,c in((1.2,"10203a"),(0,"1c6a74")):
        el(x,y,7.4+o,c); el(x+ux*4.5,y+uy*4.5,5.6+o,c)
    el(x-.7,y-1,6.4,"2fae9a"); el(x+ux*4.2-.6,y+uy*4.2-.9,4.7,"2fae9a"); el(x-ux*1-1.6,y-uy*1-2.2,3,"6fe0b0")
    for k in(-1,1):
        cx,cy=x+ux*2.2+nx*k*4.6,y+uy*2.2+ny*k*4.6; el(cx,cy,2.9,"10203a"); el(cx,cy,2.1,"fff3b0"); d.point([(round(cx+ux*.9),round(cy+uy*.9)),(round(cx),round(cy))],fill=C("141020"))
        d.point((round(x+ux*9+nx*k*1.8),round(y+uy*9+ny*k*1.8)),fill=C("10203a"))
BG=temple(); ROCKS=[(3,3),(1,11),(0,8)]; JARS=[(0,4),(0,13),(12,4)]; COLS=[(4,2,0),(8,2,1),(4,7,1),(9,7,0)]; MUSH=[(2,0),(12,10),(5,13),(9,0)]
def item(b,im,c,r,bob=0):
    x=FX+c*CE+8;y=FY+r*CE+8; ImageDraw.Draw(b,"RGBA"); s=Image.new("RGBA",b.size); ImageDraw.Draw(s).ellipse([x-5,y+4,x+6,y+8],fill=C("0c2416",130)); b.alpha_composite(s); put(b,im,x-im.width//2,y-im.height//2-bob)
def gate(b,op):
    d=ImageDraw.Draw(b); x=FX+5*CE+8-4; y=FY-16; d.rectangle([x-3,y-2,x+34,y+16],fill=C("23253a")); d.rectangle([x-2,y-1,x+33,y+15],fill=C("8f93a8")); d.line([x-2,y-1,x+33,y-1],fill=C("d8dce8")); d.rectangle([x+3,y+3,x+28,y+15],fill=C("141020"))
    for i in range(3,28,4): d.line([x+i+1,y+3,x+i+1,y+15-(8 if op else 0)],fill=C("b87a1c")); d.line([x+i,y+3,x+i,y+15-(8 if op else 0)],fill=C("ffcf4a"))
    for xx in(x-1,x+29): d.rectangle([xx,y+4,xx+2,y+8],fill=C("3ad0b0"))
def hud(b,a,best,right,rv):
    d=ImageDraw.Draw(b); 
    text(b,"PUNTOS",6,5,"ff8a7a"); text(b,a,6,15); text(b,"RÉCORD",112,5,"ff8a7a",.5); text(b,best,112,15,al=.5); text(b,right,219,5,"ff8a7a",1); text(b,rv,219,15,"ffd86a",1)
def scene_snake(t,N):
    b=BG.copy(); L=len(RT); s=t/N*L; gate(b,False)
    for x,y,r in((-9,-8,9),(206,-6,10),(-8,270,9),(208,272,8)): put(b,tree(r),x,y)
    for c,r in ROCKS: put(b,rock(),FX+c*CE-1,FY+r*CE-2)
    for c,r in JARS: item(b,jar(),c,r)
    for c,r in MUSH: item(b,mush(),c,r)
    bob=int(1.5+1.5*math.sin(t/N*2*math.pi*6))
    eat=[(3,1,apple()),(11,6,golden()),(3,10,pepper())]
    for c,r,im in eat:
        i=RT.index((c,r)); gone=(s-i)%L
        if 0<=gone<12:
            if gone<1.6: 
                k=int(gone/1.6*4); sp=spark(k); put(b,sp,FX+c*CE+2,FY+r*CE+2); text(b,{"3":"+10"}.get(str(c),"+50") if c==11 or r==1 else "TURBO",FX+c*CE+8,int(FY+r*CE-4-gone*6),"ffe88a",.5)
        else: item(b,im,c,r,bob)
    snake(b,s,15,t)
    for c,r,k in COLS: put(b,column(k),FX+c*CE,FY+r*CE-12)
    # marcador
    dk=Image.new("RGBA",(W,30),C("0e1a18",150)); b.alpha_composite(dk,(0,0)) ; gate(b,False); hud(b,"001240","008600","LLEGADA EN","01:%02d"%(42-int(t/N*8)))
    b.alpha_composite(Image.new("RGBA",(W,16),C("0e1a18",150)),(0,272))
    for i in range(3): put(b,heart(i<2),5+i*12,275)
    ap=apple()
    for i in range(8):
        im=ap if i<5 else Image.fromarray(np.where(np.array(ap)[...,3:]>0,np.array([[C("3a4a48")]],"uint8"),0).astype("uint8")); put(b,im.resize((8,9),0),88+i*10,275)
    text(b,"SALA 2",219,277,"ffffff",1)
    return b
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
BL={k:block(k) for k in MAT}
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
        x,y=((152,222),(162,226),(206,214),(214,219),(152,48),(146,120),(214,200),(148,206),(208,234))[_];m="evbvbeebv"[_]; o,a,l,h=MAT[m]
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
    return im
MINE=mine()
def lantern(t):
    im=Image.new("RGBA",(16,24)); d=ImageDraw.Draw(im); d.line([8,0,8,6],fill=C("585e78")); d.rectangle([4,6,12,8],fill=C("343850")); d.rectangle([5,9,11,17],fill=C("ffb040")); d.rectangle([6+t%2,10,10,16],fill=C("fff2b0")); d.rectangle([4,18,12,20],fill=C("343850")); d.line([4,9,4,17],fill=C("585e78")); d.line([12,9,12,17],fill=C("585e78")); return outline(im)
def goblin(t,joy):
    s=Sp(40,40); k=t%2
    s.poly("4d7a30",[(13,13),(1,7),(4,13),(13,18)]); s.poly("78b83c",[(13,13),(3,8),(6,13),(13,16)]); s.px("e88a90",(7,11),(8,12))
    s.ell("4d7a30",[11,8,28,25]); s.ell("78b83c",[11,7,28,23]); s.ell("a2d860",[13,9,20,15])
    s.ell("fff8d0",[13,13,18,18]); s.px("e8384a",(16,15),(16,16),(15,15),(15,16)); s.px("141020",(16,16))
    s.poly("5f9a34",[(18,16),(18,21),(20,22),(20,16)])
    if joy: s.poly("5a1a24",[(14,20),(17,25),(20,25),(20,20)]); s.px("ffffff",(15,20),(17,20),(19,20))
    else: s.line("2a4420",[(15,22),(20,22)]); s.px("ffffff",(16,21))
    s.poly("b87a1c",[(10,9),(12,3),(17,0),(20,0),(20,9)]); s.poly("ffcf4a",[(11,8),(13,3),(17,1),(20,1),(20,7)]); s.line("b87a1c",[(9,9),(20,9)]); s.ell("fff8d8",[17,2,22,7])
    s.poly("3a5a9a",[(13,25),(11,37),(20,37),(20,25)]); s.poly("5a86cc",[(14,25),(13,32),(20,32),(20,25)]); s.px("ffcf4a",(15,27))
    if joy: s.poly("78b83c",[(13,27),(5,18-k),(8,17-k),(15,25)])
    else: s.poly("78b83c",[(13,26),(8,33),(10,35),(15,30)])
    s.d.rectangle([12,36,17,39],fill=C("3a2420")); return finish(s)
def cart(full):
    im=Image.new("RGBA",(38,26)); d=ImageDraw.Draw(im); r=random.Random(3)
    for i in range(full):
        m=r.choice("rbgev"); x=5+(i*7)%25+r.randrange(3); y=9-(i//4)*4-r.randrange(2); o,a,l,h=MAT[m]; d.polygon([(x,y+3),(x+3,y-1),(x+6,y+3),(x+3,y+8)],fill=C(o)); d.polygon([(x+1,y+3),(x+3,y),(x+5,y+3),(x+3,y+6)],fill=C(a)); d.line([x+2,y+2,x+3,y+1],fill=C(h))
    d.polygon([(1,8),(36,8),(32,21),(5,21)],fill=C("343850")); d.polygon([(3,10),(34,10),(31,19),(7,19)],fill=C("6a7088")); d.line([1,8,36,8],fill=C("d8dce8")); d.line([4,12,33,12],fill=C("9aa4c0"))
    for x in(8,19,30): d.point((x,15),fill=C("e0e4f0"))
    for x in(10,27): d.ellipse([x-4,17,x+4,25],fill=C("1a1020")); d.ellipse([x-3,18,x+3,24],fill=C("7a4a2c")); d.point((x,21),fill=C("ffcf4a"))
    return outline(im)
BOARD=["."*9]*8+["........."]+["........."," ".replace(" ",".")*9,"ww.......","wwe...ssb","geevv.sbb","ggrvvwwbs","grrrewwss"]
BOARD=[l.ljust(9,".")[:9] for l in BOARD]
def scene_pila(t,N):
    b=MINE.copy(); d=ImageDraw.Draw(b); u=t/N
    g=[list(r) for r in BOARD]
    # fila casi llena 12..15; la pieza cae en la columna 3-5
    g[10]=list("s........"); g[11]=list("sw.....bb"); g[12]=list("wwe...ssb"); g[13]=list("gee...sbb"); g[14]=list("ggrvvwwbs"); g[15]=list("grrrewwss"); g[14][4]="v"; g[15][0]="."
    piece=[(0,0),(1,0),(2,0),(0,1),(1,1),(2,1)]; piece=[(0,0),(1,0),(2,0),(1,1),(2,1),(0,1)]
    px,land=3,12; fall=.55; phase="fall"
    if u<fall: py=-1+u/fall*(land+1); 
    else: py=land
    cells=[(px+x,py+y) for x,y in piece]
    def cell(x,y,im): put(b,im,BX+x*CS,BY+y*CS)
    cleared=u>.72
    if cleared:
        g=[list("."*9)]*2+g[:12]+g[14:]
    for y,r in enumerate(g):
        for x,c in enumerate(r):
            if c in MAT: cell(x,y,BL[c])
    if not cleared:
        if u<fall:
            gl=Image.new("RGBA",b.size); e=ImageDraw.Draw(gl)
            for x,y in piece: X,Y=BX+(px+x)*CS,BY+(land+y)*CS; e.rectangle([X,Y,X+13,Y+13],fill=C("ffd862",46),outline=C("ffd862",170))
            b.alpha_composite(gl)
        for i,(x,y) in enumerate(cells):
            if y>=-1:
                Y=BY+y*CS
                if Y>=BY-1: put(b,BL["g"],BX+x*CS,Y)
        if u>=fall+.03:
            k=(u-fall-.03)/.14; w=int(63*min(1,k*1.6)); cx=BX+63
            d.rectangle([cx-w,BY+land*CS,cx+w-1,BY+(land+2)*CS-1],fill=C("fff8d8")); d.line([cx-w,BY+land*CS-1,cx+w,BY+land*CS-1],fill=C("ffb040")); d.line([cx-w,BY+(land+2)*CS,cx+w,BY+(land+2)*CS],fill=C("ffb040"))
    if u>.60 and u<.95:
        k=(u-.6)/.35; r=random.Random(5)
        for i in range(26):
            x0=BX+r.randrange(126); vx=(r.random()-.5)*60; vy=-30-r.random()*50; x=x0+vx*k*1.4; y=BY+13*CS+vy*k*1.6+95*k*k; m=r.choice("rbgevws"); s=r.choice((2,3)); d.rectangle([x-1,y-1,x+s,y+s],fill=C("141020")); d.rectangle([x,y,x+s-1,y+s-1],fill=C(MAT[m][2]))
        text(b,"DOBLE +400",BX+63,int(BY+11*CS-k*16),"ffe88a",.5)
    # lateral
    def box(y,h,name):
        d.rectangle([160,y,216,y+h],fill=C("2a1a1c")); d.rectangle([161,y+1,215,y+h-1],fill=C("a8683a")); d.rectangle([163,y+3,213,y+h-3],fill=C("0d0a18")); text(b,name,188,y-10,"ff8a7a",.5)
    def mini(cells,m,cx,cy):
        w=max(x for x,_ in cells)+1;h=max(y for _,y in cells)+1; im=BL[m].resize((9,9),0) if m!="t" else tnt(t).resize((9,9),0)
        im=Image.fromarray(np.array(BL[m]).reshape(14,14,4)[[0,1,2,4,6,8,10,12,13]][:,[0,1,2,4,6,8,10,12,13]]) if m!="t" else tnt(t)
        st=9 if m!="t" else 14
        for x,y in cells: put(b,im,cx-w*st/2+x*st,cy-h*st/2+y*st)
    box(54,64,"SIGUE"); mini([(0,0),(0,1),(1,1),(2,1)],"b",188,68); mini([(0,0),(1,0),(1,1)],"e",188,88); mini([(0,0)],"t",188,107)
    box(134,32,"GUARDA"); mini([(0,0),(1,0),(2,0),(1,1)],"v",188,150)
    text(b,"NIVEL",160,174,"ff8a7a"); text(b,"3",216,174,al=1); text(b,"FILAS",160,186,"ff8a7a"); text(b,"24" if u>.72 else "22",216,186,al=1)
    joy=u>.6; put(b,goblin(t//3,joy),150,232-(2 if joy and t%6<3 else 0)); put(b,cart(10 if u>.72 else 7),184,246)
    put(b,lantern(t//4),142,38)
    b.alpha_composite(Image.new("RGBA",(W,29),C("0c0a16",170)),(0,0)); hud(b,"012%d00"%(8 if u>.72 else 4),"045200","LLEGADA EN","01:%02d"%(42-int(u*8)))
    return b
def shade(b,a=120): b.alpha_composite(Image.new("RGBA",b.size,C("0a1420",a)))
def cover(b,name,lines):
    shade(b,165); l=logo(name) ; l=l if l.width<=W-8 else l.resize((W-10,int(l.height*(W-10)/l.width)),0); put(b,l,(W-l.width)//2,64); text(b,"PULSA ESPACIO O CLIC",112,122,"ffd86a",.5)
    for i,s in enumerate(lines): text(b,s,112,150+i*12,al=.5)
    return b
if __name__=="__main__":
    N=96; Z=3
    fr=[(scene_snake(t,N),scene_pila(t,N)) for t in range(N)]
    c1=cover(fr[30][0].copy(),"SERPIENTE",["MOVER: FLECHAS O WASD","TURBO: ESPACIO","PAUSA: P   CERRAR: ESC"])
    c2=cover(fr[20][1].copy(),"PILA",["MOVER: FLECHAS O WASD","GIRAR: ARRIBA   SOLTAR: ESPACIO","GUARDAR: C   PAUSA: P"])
    pn=[c1,fr[30][0],c2,fr[61][1]]; sh=Image.new("RGB",(W*4*2+24,H*2),(0,0,0))
    for i,p in enumerate(pn): sh.paste(p.convert("RGB").resize((W*2,H*2),0),(i*(W*2+8),0))
    sh.save(OUT+"/muestra.png")
    def pair(a,b): o=Image.new("RGB",(W*2+6,H)); o.paste(a.convert("RGB"),(0,0)); o.paste(b.convert("RGB"),(W+6,0)); return o
    G=[pair(*f) for f in fr]; pal=G[60].quantize(255,dither=0); G=[g.quantize(palette=pal,dither=0).resize(((W*2+6)*2,H*2),0) for g in G]
    G[0].save(OUT+"/muestra.gif",save_all=True,append_images=G[1:],duration=80,loop=0,optimize=False)
