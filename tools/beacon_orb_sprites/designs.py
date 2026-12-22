"""Diseños de las balizas especiales y los orbes de Recolección (elegidos por Juan, 2026-12-21)."""
import math, numpy as np
from engine import *
R['green']=["#04180E","#0A3E22","#12733A","#26B45A","#7CF09A","#F0FFF0"]
R['amber']=["#2A0E02","#6A2404","#B24A08","#F0821A","#FFC04A","#FFF6C8"]
P2=lambda a,r,cx=.5,cy=.5:(cx+math.cos(a)*r,cy+math.sin(a)*r)
def ngon(k,r,rot=0,cx=.5,cy=.5): return [P2(rot+i*2*math.pi/k,r,cx,cy) for i in range(k)]
def seg(a,b,w):
    dx,dy=b[0]-a[0],b[1]-a[1];l=math.hypot(dx,dy);sx,sy=-dy/l*w/2,dx/l*w/2
    return [(a[0]+sx,a[1]+sy),(b[0]+sx,b[1]+sy),(b[0]-sx,b[1]-sy),(a[0]-sx,a[1]-sy)]
def disc(cx,cy,r): return (cx-r,cy-r,cx+r,cy+r)
def rim(img,c):
    m=(img[...,:3]==hx("#FF3B4E")).all(-1)&(img[...,3]>0);img[m,:3]=hx(c);return img
def rect(img,n,x0,y0,x1,y1,c):
    a=img[int(y0*n):int(y1*n)+1,int(x0*n):int(x1*n)+1];a[a[...,3]>0,:3]=hx(c)
# ---- beacons
def drifter(n):
    L=[(.05,.36),(.32,.36),(.32,.64),(.05,.64)]
    pan=M(n,polys=[L,mirror(L)]);arm=M(n,rects=[(.28,.47,.72,.53)])
    body=M(n,polys=[ngon(8,.18,math.pi/8)]);core=M(n,ells=[disc(.5,.5,.09)])
    jets=M(n,polys=[[(.42,.66),(.58,.66),(.62,.80),(.38,.80)]]);dish=M(n,ells=[(.41,.16,.59,.31)]);mast=M(n,rects=[(.48,.28,.52,.36)])
    def det(i,n):
        for x in (.14,.23,.77,.86): rect(i,n,x,.37,x,.63,"#0A0E2A")
        for x0 in (.05,.68): rect(i,n,x0,.495,x0+.26,.495,"#0A0E2A")
        rect(i,n,.44,.77,.56,.79,"#9CFBFF");dots(i,n,[(.5,.22)],"#FFE65C",2)
    return rim(render(n,[('steel',arm,.4,0),('neb',pan,.45,.25),('steel',jets,.6,0),('steel',mast,.4,0),('ivory',dish,.7,.1),('steel',body,1,.1),('glass',core,.9,.4)],det),"#8CFFBF")
def guarded(n):
    base=M(n,polys=[ngon(8,.33,math.pi/8)]);sh=[]
    for k in range(4):
        a=k*math.pi/2+math.pi/4;d=.17
        sh.append([P2(a-.52,.35),P2(a-.40,.47),P2(a+.40,.47),P2(a+.52,.35),P2(a,.28)])
    bolts=[P2(k*math.pi/2,.29) for k in range(4)]
    core=M(n,polys=[ngon(6,.13)]);lock=ring(n,.5,.5,.16,.21,gaps=4)
    def det(i,n):
        dots(i,n,bolts,"#FFC04A",3)
        rect(i,n,.47,.48,.53,.56,"#2A0E02");rect(i,n,.48,.44,.52,.45,"#2A0E02")
    return rim(render(n,[('iron',base,1,0),('gold',M(n,polys=sh),.7,.2),('steel',lock,.5,.25),('amber',core,.9,.4)],det),"#8CFFBF")
def pulse(n):
    rg=ring(n,.5,.5,.29,.38);sp=M(n,polys=[seg(P2(k*math.pi/3,.12),P2(k*math.pi/3,.33),.05) for k in range(6)])
    em=M(n,ells=[disc(*P2(k*math.pi/3,.38),.075) for k in range(6)])
    hub=M(n,ells=[disc(.5,.5,.16)]);core=M(n,ells=[disc(.5,.5,.10)])
    def det(i,n): dots(i,n,[P2(k*math.pi/3+math.pi/6,.335) for k in range(6)],"#FF8FE6",2)
    return rim(render(n,[('steel',sp,.5,0),('iron',rg,.8,.1),('mag',em,.9,.2),('steel',hub,.9,.1),('mag',core,.9,.5)],det),"#8CFFBF")
def aid(n):
    base=M(n,polys=[[(.26,.14),(.74,.14),(.86,.26),(.86,.74),(.74,.86),(.26,.86),(.14,.74),(.14,.26)]])
    arms=M(n,polys=[seg(P2(a,.36),P2(a,.49),.10) for a in (math.pi/4,3*math.pi/4,5*math.pi/4,7*math.pi/4)])
    pad=M(n,ells=[disc(.5,.5,.27)]);cr=M(n,rects=[(.44,.31,.56,.69),(.31,.44,.69,.56)])
    def det(i,n): dots(i,n,[(.22,.5),(.78,.5),(.5,.22),(.5,.78)],"#7CF09A",3)
    return rim(render(n,[('steel',arms,.5,0),('ivory',base,1,.1),('steel',pad,.6,0),('green',cr,.8,.45)],det),"#8CFFBF")
def corsair_b(n):
    hull=M(n,polys=[[(.22,.20),(.44,.13),(.70,.18),(.87,.38),(.82,.66),(.64,.86),(.34,.82),(.13,.62),(.15,.36)]])
    pl=M(n,polys=[[(.18,.30),(.40,.20),(.44,.36),(.24,.46)],[(.62,.62),(.80,.56),(.74,.74),(.60,.80)]])
    spk=M(n,polys=[[P2(a-.13,.33),P2(a,.49),P2(a+.13,.33)] for a in (.35,1.75,2.7,3.9,5.3)])
    sk=M(n,ells=[(.35,.32,.65,.58)],rects=[(.42,.54,.58,.67)])
    def det(i,n):
        for x in (.43,.57):
            yy,xx=np.mgrid[0:n,0:n];i[np.hypot((xx+.5)/n-x,(yy+.5)/n-.46)<.043,:3]=hx("#1A0604")
            dots(i,n,[(x,.46)],"#FF9A3C",2)
        for x in (.46,.5,.54): rect(i,n,x,.61,x,.67,"#1A1610")
        rect(i,n,.49,.52,.51,.54,"#1A1610");dots(i,n,[(.23,.34),(.38,.25),(.76,.60),(.65,.75)],"#FFE0A8",1)
    return rim(render(n,[('steel',spk,.5,0),('rust',hull,1,0),('iron',pl,.4,.3),('ivory',sk,.9,.35)],det),"#8CFFBF")

def shard(n):
    a=M(n,polys=[[(.5,.04),(.78,.42),(.5,.96),(.22,.42)]]);b=M(n,polys=[[(.5,.18),(.62,.42),(.5,.74),(.38,.42)]])
    return rim(render(n,[('neb',a,1,0),('glass',b,.7,.35)],lambda i,n:dots(i,n,[(.42,.32)],"#FFFFFF",2)),"#D8E4FF")
def gold_o(n):
    a=M(n,polys=[ngon(6,.45,math.pi/6)]);b=M(n,polys=[ngon(6,.26,math.pi/6)])
    def det(i,n): dots(i,n,[(.38,.34)],"#FFFFFF",2);rect(i,n,.46,.34,.54,.66,"#4A2C06");rect(i,n,.36,.46,.64,.54,"#4A2C06")
    return rim(render(n,[('gold',a,1,0),('gold',b,.6,.4)],det),"#FFF4B0")
def cluster(n):
    q=lambda x,y,w,h:[(x,y-h),(x+w,y-h*.2),(x,y+h),(x-w,y-h*.2)]
    return rim(render(n,[('glass',M(n,polys=[q(.25,.58,.16,.32)]),.9,0),('glass',M(n,polys=[q(.75,.58,.16,.32)]),.9,0),('neb',M(n,polys=[q(.5,.46,.20,.42)]),1,.15)],lambda i,n:dots(i,n,[(.45,.32),(.22,.48),(.72,.48)],"#FFFFFF",2)),"#D8E4FF")
def swift(n):
    t=M(n,polys=[[(.02,.96),(.42,.36),(.68,.62)],[(.04,.62),(.40,.34),(.48,.48)],[(.36,.98),(.52,.54),(.68,.62)]]);h=M(n,ells=[disc(.66,.34,.27)])
    return rim(render(n,[('green',t,.6,.05),('green',h,1,.2)],lambda i,n:dots(i,n,[(.58,.24)],"#FFFFFF",3)),"#D6FFDC")
def volatile(n):
    s=M(n,polys=[[P2(a-.24,.27),P2(a,.49),P2(a+.24,.27)] for a in [k*math.pi/4 for k in range(8)]]);b=M(n,ells=[disc(.5,.5,.31)]);c=M(n,ells=[disc(.5,.5,.15)])
    return rim(render(n,[('iron',s,.6,.1),('rust',b,1,0),('amber',c,.9,.5)],lambda i,n:dots(i,n,[P2(k*math.pi/2+.78,.23) for k in range(4)],"#FFC04A",2)),"#FFE0A8")


def corrupt(n):
    b=M(n,ells=[disc(.5,.5,.42)]);th=M(n,polys=[[P2(a-.2,.36),P2(a+.1,.5),P2(a+.2,.36)] for a in (.5,1.6,2.9,4.1,5.4)]);e=M(n,polys=[[(.22,.5),(.5,.32),(.78,.5),(.5,.68)]])
    def det(i,n): rect(i,n,.47,.38,.53,.62,"#14000A");dots(i,n,[(.38,.46)],"#FFFFFF",2)
    return rim(render(n,[('void',th,.6,.1),('void',b,1,.1),('core',e,.8,.45)],det),"#FF5A6E")
BEACONS = {"drifter": drifter, "guarded": guarded, "pulse": pulse, "aid": aid, "corsair": corsair_b}
ORBS = {"crystal": shard, "gold": gold_o, "cluster": cluster, "swift": swift, "volatile": volatile, "corrupt": corrupt}
