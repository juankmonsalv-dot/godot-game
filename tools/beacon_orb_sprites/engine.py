import numpy as np, math, random
from PIL import Image, ImageDraw, ImageFilter
S=6
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
def hx(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],np.uint8)
R={
 'flesh':["#1E0A24","#43123E","#7A1E5A","#B4387A","#E86FA6","#FFD0E4"],
 'chitin':["#0B1A14","#123A2A","#1E6544","#34A060","#7EDC8C","#E2FFD8"],
 'rust':["#1E0E08","#4A1E0E","#80361A","#B85A26","#E89548","#FFE0A8"],
 'iron':["#0E1018","#232838","#3C4660","#61708E","#9AAAC4","#E4ECF8"],
 'teal':["#06161A","#0E3236","#165A5C","#2A8C86","#5CC8B8","#D4FFF2"],
 'ivory':["#1A1610","#3E3626","#6E6044","#A89468","#DCCCA0","#FFFBEA"],
 'gold':["#1E1204","#4A2C06","#82520C","#C48A18","#F0C040","#FFF4B0"],
 'neb':["#0A0E2A","#1C2060","#33409A","#5A6CD4","#9AB0FF","#E8F0FF"],
 'jelly':["#1A0830","#3A1260","#6A2898","#A050D0","#D898F4","#FFF0FF"],
 'void':["#06030C","#160A26","#2C1446","#4A2470","#7A44A8","#C8A0F0"],
 'steel':["#0C0E12","#20242C","#3A404C","#5C6472","#949CA8","#E6EAF0"],
 'bronze':["#160C06","#3A2210","#6A3E1A","#A0642A","#D49A50","#FFE4B4"],
 'glass':["#04202A","#0A4A5A","#12808E","#2ED0D8","#9CFBFF","#FFFFFF"],
 'core':["#2A0606","#5E0E0E","#A0201A","#E04A2A","#FF9A5A","#FFF0C8"],
 'mag':["#2A0626","#5E0E52","#9A1E83","#D63FB8","#FF8FE6","#FFE4FA"],
}
def M(n,polys=(),ells=(),rects=()):
    im=Image.new("L",(n*S,n*S),0);d=ImageDraw.Draw(im)
    for p in polys: d.polygon([(x*n*S,y*n*S) for x,y in p],fill=255)
    for e in ells: d.ellipse([v*n*S for v in e],fill=255)
    for r in rects: d.rectangle([v*n*S for v in r],fill=255)
    return im
def mirror(p): return [(1-x,y) for x,y in p]
def ring(n,cx,cy,r0,r1,gaps=0,ang=0):
    im=Image.new("L",(n*S,n*S),0);d=ImageDraw.Draw(im)
    d.ellipse([(cx-r1)*n*S,(cy-r1)*n*S,(cx+r1)*n*S,(cy+r1)*n*S],fill=255)
    d.ellipse([(cx-r0)*n*S,(cy-r0)*n*S,(cx+r0)*n*S,(cy+r0)*n*S],fill=0)
    if gaps:
        for i in range(gaps):
            a=ang+i*2*math.pi/gaps
            d.pieslice([(cx-r1-.1)*n*S,(cy-r1-.1)*n*S,(cx+r1+.1)*n*S,(cy+r1+.1)*n*S],math.degrees(a)-8,math.degrees(a)+8,fill=0)
    return im
def edt(im,maxit):
    # approximate distance via repeated min filter at reduced cost
    a=np.asarray(im,np.float32)/255;acc=a.copy();cur=im
    for _ in range(maxit):
        cur=cur.filter(ImageFilter.MinFilter(3));b=np.asarray(cur,np.float32)/255
        if b.sum()==0: break
        acc+=b
    return acc
def down(a,n): return a.reshape(n,S,n,S).mean(axis=(1,3))
def render(n,parts,details=None):
    """parts: list of (ramp,mask,k,offset)"""
    H=np.zeros((n,n),np.float32);P=np.full((n,n),-1,np.int32);cover=np.zeros((n,n),bool)
    for i,(rname,m,k,off) in enumerate(parts):
        dm=edt(m,n*S//7);dm=np.sqrt(dm/max(dm.max(),1))*k
        hd=down(dm,n);md=down(np.asarray(m,np.float32)/255,n);sel=md>.5
        H[sel]=hd[sel]+off;P[sel]=i;cover|=sel
    gy,gx=np.gradient(H);nx,ny=-gx*n*.12,-gy*n*.12
    l=np.array([-.55,-.7,.45]);l/=np.linalg.norm(l)
    lam=(nx*l[0]+ny*l[1]+l[2])/np.sqrt(nx**2+ny**2+1);lam=np.clip(lam*.85+H*.25,0,1.2)
    img=np.zeros((n,n,4),np.uint8)
    yy,xx=np.mgrid[0:n,0:n];dith=(BAYER[yy%4,xx%4]-.5)*.5
    for i,(rname,m,k,off) in enumerate(parts):
        sel=P==i;ramp=np.array([hx(c) for c in R[rname]])
        idx=np.clip(np.round(lam*5+dith),0,5).astype(int)
        img[sel,:3]=ramp[idx[sel]];img[sel,3]=255
    if details: details(img,n)
    # double outline: dark then red ring
    for col in (hx("#07071A"),hx("#FF3B4E")):
        a=img[...,3]>0;nb=np.zeros_like(a)
        nb[1:]|=a[:-1];nb[:-1]|=a[1:];nb[:,1:]|=a[:,:-1];nb[:,:-1]|=a[:,1:]
        e=nb&~a;img[e,:3]=col;img[e,3]=255
    return img
def px(img,pts,c):
    c=hx(c)
    for x,y in pts:
        if 0<=y<img.shape[0] and 0<=x<img.shape[1] and img[y,x,3]: img[y,x,:3]=c
def dots(img,n,coords,c,r=1):
    for fx,fy in coords:
        x,y=int(fx*n),int(fy*n)
        px(img,[(x+i,y+j) for i in range(-r+1,r) for j in range(-r+1,r)] if r>1 else [(x,y)],c)

