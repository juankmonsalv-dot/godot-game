"""Sprites de las cinco facciones que eligió Juan (2026-12-24, issue 242), con su paleta aprobada.

Los tres primeros de cada facción vienen del hilo "Diseñar facciones nuevas"; el cuarto, de
themes_factions.py. Cada función (h, s, c) recibe casco, segundo material y color de la facción.
"""
import random

import numpy as np

import themes_factions
from engine import sym
from themes import IRON, P
from themes_v3 import spec, taper
from themes_v5 import disc, dots, ngon, polar, spike

P0 = P


def gear(cx,cy,r,k,w=.05,ex=.05): return [disc(cx,cy,r)]+[spike(cx,cy,r*.6,r+ex,360*i/k,w) for i in range(k)]


def ring(cx,cy,r,w): return [("line",[polar(cx,cy,r,a) for a in range(0,361,8)],w)]


def rect(a,b,c,d): return ("rect",(a,b,c,d))


def stripes(x0,x1,y0,y1,k):
    w=(x1-x0)/(2*k); return [("poly",[(x0+2*i*w+w,y0),(x0+2*i*w+2*w,y0),(x0+2*i*w+w,y1),(x0+2*i*w,y1)]) for i in range(k)]


def wedge(cx,cy,r,a0,a1): return ("poly",[(cx,cy)]+[polar(cx,cy,r,a0+(a1-a0)*i/8) for i in range(9)])


def miners(h,s,c):
    b="#15130e"
    a=spec(56,{},[P(s,[rect(.08,.30,.24,.82)],True,h=.7,round=.1),P(h,[("poly",sym([(.5,.22),(.30,.26),(.24,.40),(.26,.80),(.5,.86)]))],round=.1),
      P(s,[("poly",sym([(.5,.06),(.14,.10),(.18,.26),(.5,.30)]))],h=.8,lift=.3,round=.08),P(s,[rect(.36,.42,.64,.74)],h=.3,lift=.3)],
      [(b,stripes(.30,.70,.78,.84,4)),(b,[rect(.08,y,.24,y+.03) for y in(.40,.52,.64)],True),("#8a7a66",[ngon(.45,.55,.07,6),ngon(.56,.62,.06,5)]),(c,dots([(.29,.34),(.71,.34)],.03))])
    m=spec(64,{},[P(s,[("line",[(.36,.50),(.14,.36),(.16,.14)],.06)],True,h=.6),P(s,[("poly",[(.08,.18),(.10,.04),(.24,.04),(.25,.18)])],True,h=.7,lift=.3),
      P(h,[ngon(.5,.56,.30,8,22.5)],round=.12),P(s,[ngon(.5,.56,.19,8,22.5)],h=.5,lift=.3),P(h,[rect(.45,.10,.55,.36)],h=.6,lift=.2)]+
      [P(["#3a0a04","#6a1408","#a0240e","#cc3c1c","#ec6236","#ffa07a"],[rect(x,.44,x+.07,.68)],h=.7,lift=.6) for x in(.385,.465,.545)],
      [(b,[rect(.37,.53,.63,.56)]),(c,[disc(.5,.12,.035)]),(c,dots([(.17,.10),(.83,.10)],.025)),(b,stripes(.36,.64,.79,.84,3))])
    g=spec(92,{},[P(s,[rect(.06,.36,.22,.92)],True,h=.8,round=.1),P(h,[("poly",sym([(.5,.34),(.24,.38),(.20,.56),(.24,.90),(.5,.94)]))],round=.12),
      P(s,[("poly",[(.30,.40),(.18,.24),(.26,.20),(.40,.40)])],True,h=.7),P(s,gear(.5,.20,.15,12,.035,.05)+gear(.24,.18,.12,10,.03,.04)+gear(.76,.18,.12,10,.03,.04),h=.9,lift=.4),
      P(h,[disc(.5,.20,.07),disc(.24,.18,.055),disc(.76,.18,.055)],h=.5,lift=.8),P(s,[rect(.34,.50,.66,.80)],h=.5,lift=.4,round=.1),P(h,[rect(.40,.55,.60,.70)],h=.5,lift=.6)],
      [(b,[rect(.06,y,.22,y+.02) for y in(.44,.52,.60,.68,.76,.84)],True),(b,stripes(.28,.72,.84,.90,6)),(c,[rect(.43,.58,.57,.62)]),(c,dots([(.28,.46),(.72,.46)],.025))])
    return a,m,g


def carnival(h,s,c):
    g="#ffe28a"
    def tent(n,r,k):
        return [P(s,[disc(.5,.5,r)],h=.9,round=.4),P(h,[wedge(.5,.5,r-.005,360*i/k,360*(i+.5)/k) for i in range(k)],h=.9,round=.4)]
    a=spec(52,{},[P(s,[("line",[(.5,.70),(.46,.80),(.54,.88),(.5,.97)],.02)],h=.2),P(h,[("ell",(.24,.08,.76,.70))],round=.45),P(s,[("ell",(.42,.08,.58,.70))],h=1.05,lift=.1,round=.4),P(h,[("poly",[(.5,.66),(.42,.77),(.58,.77)])],h=.4)],
      [("#ffffff",[("ell",(.31,.18,.37,.30))]),(g,dots([(.33,.58),(.5,.66),(.67,.58)],.022))])
    m=spec(68,{},[P(IRON,ring(.5,.52,.36,.035),h=.4),P(h,[("poly",sym([(.5,.26),(.40,.32),(.35,.52),(.40,.74),(.5,.80)]))]),P(s,[rect(.37,.40,.63,.46),rect(.36,.60,.64,.66)],h=.5,lift=.3)]+
      [P(r,[disc(*polar(.5,.52,.36,d),.105)],h=1,lift=.3,round=.4) for r,d in((h,270),(s,30),(h,150))],
      [(g,dots([polar(.5,.52,.36,d) for d in(0,60,90,120,180,210,240,300,330)],.018)),(g,[rect(.47,.50,.53,.56)])])
    b=spec(92,{},[P(h,[("poly",[polar(.5,.5,.47,a-7),polar(.5,.5,.47,a+7),polar(.5,.5,.36,a+13),polar(.5,.5,.36,a-13)]) for a in range(0,360,45)],h=.5)]+tent(92,.38,8)+
      [P(["#3a2406","#6a420c","#9a6a14","#c8961e","#ecc244","#fff08a"],ring(.5,.5,.385,.03),h=.5,lift=.5),P(s,[disc(.5,.5,.12)],h=.9,lift=.6),P(h,[disc(.5,.5,.07)],h=.6,lift=.9)],
      [(g,dots([polar(.5,.5,.385,a) for a in range(0,360,15)],.013)),("#fffbea",[disc(.5,.5,.025)])])
    return a,m,b


def clockmakers(h,s,c):
    k="#2a1c12"
    def hand(cx,cy,r,d,w): return taper(cx,cy,*polar(cx,cy,r,d),w,.006)
    a=spec(52,{},[P(s,[("poly",sym([(.5,.02),(.46,.18),(.44,.40),(.5,.44)]))],h=.7),P(s,[("poly",[(.36,.66),(.24,.94),(.44,.80)])],True,h=.5),P(s,[disc(.5,.56,.27)],round=.1),P(h,[disc(.5,.56,.20)],h=.5,lift=.2)],
      [(k,[hand(.5,.56,.17,-90,.02),hand(.5,.56,.11,20,.02)]),(k,dots([polar(.5,.56,.165,a) for a in range(0,360,45)],.013)),(c,[disc(.5,.56,.035)])])
    m=spec(76,{},[P(s,[rect(.485,.20,.515,.74)],h=.5),P(s,[("poly",[(.46,.10),(.10,.20),(.06,.34),(.20,.28),(.46,.30)])],True,h=.6),P(h,[ngon(.5,.20,.14,6,30)],h=.8,lift=.3),P(s,[disc(.5,.78,.18)],h=.9,lift=.2,round=.1),P(h,[disc(.5,.78,.125)],h=.8,lift=.5,round=.35)],
      [(k,ring(.5,.78,.09,.014)),(c,[disc(.5,.78,.035)]),(c,[disc(.5,.20,.045)]),(k,[("line",[(.14,.25),(.42,.21)],.014)],True)])
    g=spec(96,{},[P(s,gear(.5,.5,.41,24,.03,.05),round=.06),P(h,[disc(.5,.5,.34)],h=.5,lift=.3),P(s,gear(.36,.60,.10,10,.022,.025)+gear(.62,.63,.075,8,.02,.022),h=.4,lift=.4),P(s,ring(.5,.5,.33,.02),h=.4,lift=.6)],
      [(k,[("line",[polar(.5,.5,.27,a),polar(.5,.5,.305,a)],.02 if a%90 else .035) for a in range(0,360,30)]),(k,[hand(.5,.5,.27,-90,.028),hand(.5,.5,.19,-38,.03)]),(k,[disc(.5,.5,.05)]),(c,[disc(.5,.5,.025)])])
    return a,m,g


def eclipse(h,s,c):
    P=lambda r,*a,**k:P0(r,*a,**dict(k,bright=-.32 if r is h else 0))
    a=spec(52,{},[P(s,[disc(.5,.5,.30)],round=.1),P(h,[disc(.52,.52,.27)],h=.8,lift=.3,round=.4),P(s,[("poly",sym([(.5,.02),(.47,.12),(.46,.24),(.5,.26)]))],h=.5)],[(c,[disc(.32,.32,.025)])])
    m=spec(76,{},[P(h,[("poly",[(.40,.40),(.04,.58),(.12,.94),(.24,.70),(.44,.72)])],True,h=.6),P(s,[("line",[(.40,.41),(.05,.585),(.12,.92)],.014)],True,h=.3),P(s,[taper(.5,.5,*polar(.5,.46,.44,a),.022,.004) for a in(-90,-122,-58)],h=.6),
      P(s,[disc(.5,.50,.23)],h=.6,lift=.2),P(h,[disc(.5,.51,.195)],h=.9,lift=.4,round=.4)],[(c,[polar and wedge(.5,.50,.17,205,250)]),("#0a0a10",[wedge(.53,.53,.19,190,265)])])
    g=spec(96,{},[P(s,[spike(.5,.5,.30,.49 if i%2==0 else .42,i*22.5,.035) for i in range(16)],h=.7),P(s,[disc(.5,.5,.35)],h=.6,lift=.1,round=.06),P(h,[disc(.5,.5,.315)],h=1,lift=.4,round=.4),P(s,ring(.5,.5,.20,.016),h=.3,lift=1.2),P(h,[ngon(.5,.5,.10,4)],h=.8,lift=1.3)],
      [(c,[ngon(.5,.5,.045,4)]),(c,dots([polar(.5,.5,.20,a) for a in range(0,360,45)],.012))])
    return a,m,g


def glitch(im,seed):
    r=random.Random(seed);n=im.shape[0];o=im.copy();y=2
    while y<n-2:
        k=r.randint(2,6);d=r.choice([0,0,0,-3,2,4,-2]);
        if d:o[y:y+k]=np.roll(im[y:y+k],d,1)
        y+=k+r.randint(1,4)
    return o


def signal(h,s,c):
    w="#ffe6ff"
    a=spec(56,{},[P(h,[("poly",sym([(.5,.10),(.38,.30),(.20,.72),(.36,.66),(.40,.86),(.5,.80)]))],round=.12),P(s,[("poly",sym([(.5,.26),(.43,.42),(.42,.62),(.5,.68)]))],h=.6,lift=.3)],[(c,[rect(.24,.52,.76,.55)]),(w,[rect(.46,.40,.54,.47)])])
    m=spec(72,{},[P(h,[rect(.10,.34,.30,.76),rect(.70,.24,.90,.66)],h=.7,round=.1),P(h,[rect(.34,.12,.66,.90)],h=.8,round=.12),P(s,[rect(.40,.22,.60,.60)],h=.5,lift=.3)],
      [(c,[rect(.12,y,.28,y+.03) for y in(.40,.50,.60)]+[rect(.72,y,.88,y+.03) for y in(.30,.40,.50)]),(w,[rect(.43,.28,.52,.32),rect(.46,.36,.57,.40),rect(.43,.44,.49,.48)]),(c,[rect(.38,.72,.62,.76)])])
    g=spec(96,{},[P(h,[("poly",[(.46,.46),(.10,.94),(.18,.96),(.52,.56)])],True,h=.5),P(h,[rect(.26,.70,.74,.745)],h=.4),P(h,[("ell",(.10,.10,.90,.62))],h=.9,round=.12),P(s,[("ell",(.18,.16,.82,.56))],h=.5,lift=.2),P(h,[("ell",(.28,.23,.72,.49))],h=.5,lift=.5),
      P(s,[rect(.48,.02,.52,.38)],h=.6,lift=.8),P(h,[ngon(.5,.36,.07,6)],h=.8,lift=1)],[(w,[disc(.5,.36,.03)]),(c,[disc(.5,.04,.03)]),(c,[("line",[(.24,.36),(.34,.36)],.014)],True),(c,[rect(.44,.80,.56,.83)])])
    return a,m,g


def acrobat(h, s, c):
    """Acróbata: aro de equilibrio con un cuerpo a rayas en el centro; lo dispara el cañón de feria."""
    return spec(48, {}, [
        P(s, [spike(.5, .54, .20, .47, a, .075) for a in (90, 210, 330)], h=.5, round=.1),
        P(h, ring(.5, .54, .31, .06), h=.6, lift=.2),
        P(h, [("poly", sym([(.5, .06), (.38, .34), (.36, .60), (.44, .80), (.5, .82)]))], h=.9, lift=.4, round=.2),
        P(s, [rect(.38, .38, .62, .45), rect(.37, .56, .63, .63)], h=.7, lift=.7),
    ], [("#ffe28a", dots([polar(.5, .54, .31, a) for a in (0, 45, 135, 180, 225, 315)], .025)), (c, [rect(.46, .16, .54, .24)])])


# Paletas aprobadas: casco, segundo material y color de la facción.
PALETTES = {
    "miners": (["#2a1c02", "#5a4004", "#92700a", "#c89c10", "#f0c81c", "#fff08a"],
        ["#0e0f12", "#1c1e24", "#2e3138", "#464a54", "#646a76", "#8c94a2"], "#ffdc1a"),
    "carnival": (["#2e0410", "#5e0a20", "#981432", "#cc2244", "#f0446a", "#ff94a8"],
        ["#4a3524", "#7c6248", "#b09470", "#dcc49a", "#f6e6c4", "#fffbea"], "#ff2f6a"),
    "clockmakers": (["#3a2f22", "#6a5a42", "#a08c68", "#ccb88e", "#eadcb8", "#fffaea"],
        ["#2e1a06", "#5a360c", "#8a5a16", "#ba8428", "#e0b04a", "#ffe49a"], "#fff0b0"),
    "eclipse": (["#060403", "#120d08", "#20180e", "#332718", "#504028", "#7c6844"],
        ["#3c2a10", "#6a4e1e", "#9c7a34", "#c8a458", "#ead090", "#fff6d8"], "#ffffff"),
    "signal": (["#17191d", "#2f333a", "#50565f", "#7a828c", "#a8b0b8", "#dce2e6"],
        ["#36042e", "#660a58", "#9c1488", "#d022b8", "#ff58ec", "#ffb8f8"], "#ff2cf0"),
}
IDS = {
    "miners": ["rock_hauler", "blaster", "quarry_digger", "mine_cart"],
    "carnival": ["balloon", "juggler", "big_top", "stunt_cannon"],
    "clockmakers": ["second_hand", "pendulum", "great_dial", "hourglass"],
    "eclipse": ["page_disc", "herald", "umbra", "duelist"],
    "signal": ["echo", "glitcher", "repeater", "mirror_feed"],
}
FIRST = {"miners": miners, "carnival": carnival, "clockmakers": clockmakers, "eclipse": eclipse, "signal": signal}


def build() -> dict:
    """{id de enemigo: sprite}. "post" se aplica al arreglo ya dibujado (cortes de señal)."""
    out = {}
    for faction, ids in IDS.items():
        palette = PALETTES[faction]
        for i, sprite in enumerate([*FIRST[faction](*palette), themes_factions.NEW[faction](*palette)]):
            if i < 3:
                sprite.update(outline_color="#060509", bevel=True, dither=.45)
                if faction == "signal":
                    sprite["post"] = lambda im, seed=i + 3: glitch(im, seed)
            out[ids[i]] = sprite
    out["acrobat"] = acrobat(*PALETTES["carnival"])
    out["acrobat"].update(outline_color="#060509", bevel=True, dither=.45)
    return out


NEW = build()
