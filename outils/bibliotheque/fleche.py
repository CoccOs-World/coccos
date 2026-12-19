"""Ajoute une flèche de mouvement sur un dessin, sans le redessiner (prendre, donner : 19/12/2026).
Les originaux sans flèche sont gardés dans sources/originaux/remplaces/. Points de la courbe en pixels de la source."""
import sys, math
from PIL import Image, ImageDraw
S=4
def bez(p0,p1,p2,n=60):
    return [((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0],(1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]) for t in [i/n for i in range(n+1)]]
def fleche(src,dst,p0,p1,p2,larg=20,tete=34,coul=(232,120,48),bord=(96,56,32),eb=5):
    im=Image.open(src).convert('RGB'); W,H=im.size
    cal=Image.new('RGBA',(W*S,H*S),(0,0,0,0)); d=ImageDraw.Draw(cal)
    pts=bez(p0,p1,p2)
    # la pointe : dernier segment
    (x1,y1),(x2,y2)=pts[-6],pts[-1]; a=math.atan2(y2-y1,x2-x1)
    corps=pts[:-5]
    def trace(l,t,c):
        for i,(x,y) in enumerate(corps):
            # queue qui s'affine : trait de mouvement
            r=l/2*(0.45+0.55*i/len(corps))
            d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=c)
        bx,by=corps[-1]; tip=(bx+t*1.25*math.cos(a),by+t*1.25*math.sin(a))
        g=(bx+t*math.cos(a+math.pi/2),by+t*math.sin(a+math.pi/2)); dr=(bx-t*math.cos(a+math.pi/2),by-t*math.sin(a+math.pi/2))
        d.polygon([(p[0]*S,p[1]*S) for p in (tip,g,dr)],fill=c)
    trace(larg+2*eb,tete+eb*1.6,bord+(255,)); trace(larg,tete-eb*0.6,coul+(255,))
    cal=cal.resize((W,H),Image.LANCZOS); im.paste(cal,(0,0),cal); im.save(dst)
B='classeur/bibliotheque/sources/originaux/remplaces/'
O='classeur/bibliotheque/sources/actions/'
fleche(B+'prendre-sans-fleche.png',O+'prendre.png',(520,585),(610,480),(480,385),larg=18,tete=30)
fleche(B+'donner-sans-fleche.png',O+'donner.png',(448,372),(548,340),(532,428),larg=18,tete=30)
