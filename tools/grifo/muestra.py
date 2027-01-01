import sys; sys.path.insert(0,sys.argv[1])
from art import *
G=ground(); N=48; frames=[]
def put(b,im,x,y): b.alpha_composite(im,(int(x),int(y))) if x>=0 and y>=0 else b.paste(im,(int(x),int(y)),im)
font=ImageFont.truetype(sys.argv[2],11)
big=G.convert("RGBA"); c1,c2=cloud(1,96,38),cloud(4,70,32)
for t in range(N):
    b=Image.new("RGBA",(W,H)); off=int(t*576/N)
    for o in(-576,0): b.paste(big,(0,off+o)); 
    if off+H-576<0: pass
    b.paste(big,(0,off-576))
    gx=82+math.sin(t/N*2*math.pi)*34; gy=212+math.sin(t/N*4*math.pi)*5
    en=[("h",20+math.sin(t/N*4*math.pi)*9,118),("h",168+math.sin(t/N*4*math.pi+2)*9,136),("g",30,(t*5+8)%(N*5)+60-40),("g",164,(t*5+150)%(N*5)+20)]
    boss=airship(t//2); bx=(W-150)//2+math.sin(t/N*2*math.pi)*12; by=22
    put(b,shadow(boss),bx+62,by+66); put(b,shadow(griffin(t//2)),gx+38,gy+44)
    for k,x,y in en: put(b,shadow(harpy(t//2) if k=="h" else gyro(t)),x+22,y+30)
    for o in(-384,0): 
        put(b,c1,-22,(t*8+60)%384+o); put(b,c2,168,(t*8+270)%384+o)
    put(b,boss,bx,by)
    for k,x,y in en: put(b,harpy(t//2) if k=="h" else gyro(t),x,y)
    for i in range(7):
        an=math.radians(30+i*20); R=(t*4)%64
        for z in(0,64,128): put(b,orb(t),bx+71+math.cos(an)*(R+z),by+62+math.sin(an)*(R+z))
    for i in range(6):
        y=gy-4-((t*12)%24)-i*24
        if y>96: put(b,shot(),gx+21,y); put(b,shot(),gx+34,y)
    ph=t%12; put(b,boom(ph),bx+30+(t//12%2)*40,by+14)
    put(b,boom((t+6)%16*.7),158,170)
    put(b,griffin(t//2),gx,gy)
    d=ImageDraw.Draw(b); d.fontmode="1"
    def tx(x,y,s,c,a="la"):
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1),(1,1)): d.text((x+dx,y+dy),s,font=font,fill=hx("141020"),anchor=a)
        d.text((x,y),s,font=font,fill=hx(c),anchor=a)
    tx(6,4,"%06d"%(12450+t*10),"ffffff"); tx(W-6,4,"LLEGADA 00:42","ffd86a","ra")
    d.rectangle([40,18,W-40,23],fill=hx("141020")); d.rectangle([41,19,41+int((W-82)*.62),22],fill=hx("e8483a")); d.line([41,19,41+int((W-82)*.62),19],fill=hx("ffb080"))
    for i in range(3):
        x=7+i*13;y=H-15; d.polygon([(x,y+3),(x+2,y),(x+5,y+2),(x+8,y),(x+10,y+3),(x+5,y+10)],fill=hx("e8384a"),outline=hx("141020")); d.point((x+3,y+3),fill=hx("ffd0d0"))
    for i in range(2):
        x=W-18-i*15;y=H-17; d.ellipse([x,y,x+11,y+11],fill=hx("3a6ad8"),outline=hx("141020")); d.ellipse([x+2,y+2,x+6,y+6],fill=hx("a8d8ff"))
    frames.append(b.convert("RGB").resize((W*3,H*3),0))
o=sys.argv[3]; frames[9].save(o+"/muestra.png")
pal=frames[0].quantize(255,dither=0)
frames[0].save(o+"/muestra.gif",save_all=True,append_images=frames[1:],duration=60,loop=0,optimize=False)
sh=Image.new("RGBA",(300,110),hx("3c4a5a")+(255,)); x=4
for im in(griffin(0),griffin(1),griffin(2),gyro(0),harpy(0),harpy(2)): sh.alpha_composite(im,(x,4)); x+=im.width+2
sh.resize((1200,440),0).save(o+"/hoja.png")
