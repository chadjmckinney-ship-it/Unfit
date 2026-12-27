"""Blender 5.2, from project root. Optional species names after --.
blender -b --factory-startup --python-exit-code 1 --python art/capwood_fauna.py
godot --headless --path . -s art/bake_capwood.gd
"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent))
from capwood_sculpt import (
    BARK, CAP, COAL, ENAMEL, EYE, GILL, HIDE, INCLUSION, LIGHT, MOSS, PEARL, RESIN, WINE, DRIP,
    Body, Creature, V, col, cos, exp, eyes, legs, limb, np, pi, sides, sin, tau, tint
)


def lanternback(m):
    b = m.skin
    ivory, lilac, dusk = 'e3cdbb','aa8aa9','694a71'
    m.bone('body',None,(0,1.68,.34))
    m.bone('chest','body',(0,1.64,-.34))
    m.bone('neck','chest',(0,1.66,-.56))
    m.bone('neck2','neck',(0,1.48,-1.22))
    m.bone('head','neck2',(0,1.42,-1.83))
    m.bone('jaw','head',(0,1.38,-1.91))
    m.chain('tail','body',[(0,1.69,.72),(0,1.64,.91),(0,1.58,1.03)])
    m.bone('fan','chest',(0,1.78,-.22))
    front = [(.204,1.59,-.44),(.253,1.15,-.22),(.265,.695,-.455),(.266,.194,-.523)]
    rear = [(.184,1.62,.54),(.235,1.21,.28),(.265,.788,.676),(.27,.196,.535)]
    legs(m,front,rear)
    b.ball('chest',(0,1.635,-.36),(.323,.322,.548),lilac,.115)
    b.ball('body',(0,1.685,.36),(.29,.255,.556),lilac,.18)
    b.cone('body',(0,1.67,-.23),(0,1.72,.42),.271,.215,ivory,.11)
    b.cone('chest',(0,1.515,-.575),(0,1.562,.165),.19,.13,ivory,.13)
    for prefix,pts,rs in [('f',front,[.146,.092,.052,.046]),('h',rear,[.17,.119,.061,.046])]:
        limb(b,prefix+'*',pts,rs,lilac)
        x,y,z = pts[-1]
        b.ball(prefix+'*2',pts[2],(.067,.084,.077),ivory,.035,True)
        b.ball(prefix+'*4',(x,.112,z-.04),(.095,.085,.11),ivory,.063,True)
        for j in [-1.2,0,1.2]:
            knuckle = (x+j*.066,.066,z-.17+.02*j*j)
            tip = (x+j*.118,.02,z-.365+.052*j*j)
            b.cone(prefix+'*4',(x+.03*j,.115,z-.03),knuckle,.054,.045,ivory,.036,True)
            b.cone(prefix+'*4',knuckle,tip,.045,.021,'a98a8a',.02,True)
        b.cone(prefix+'*4',(x,.111,z),(x,.04,z+.094),.05,.039,dusk,.035,True)
    b.ball('h*1',(.168,1.588,.55),(.168,.21,.273),lilac,.1,True)
    b.cone('h*1',(.167,1.58,.655),(.216,1.23,.34),.164,.09,'bb96a6',.075,True)
    b.cone('f*1',(.202,1.67,-.56),(.248,1.162,-.271),.123,.067,ivory,.08,True)
    b.cone('neck',(0,1.654,-.54),(0,1.48,-1.22),.224,.112,lilac,.136)
    b.cone('neck2',(0,1.48,-1.22),(0,1.425,-1.887),.115,.092,ivory,.074)
    b.cone('neck2',(0,1.56,-1.18),(0,1.51,-1.89),.069,.057,lilac,.052)
    b.ball('head',(0,1.42,-1.964),(.124,.127,.232),ivory,.05)
    b.cone('head',(0,1.42,-2.026),(0,1.278,-2.309),.105,.058,ivory,.056)
    b.ball('head',(.088,1.44,-2.033),(.061,.062,.086),dusk,.029,True)
    b.cone('head',(.087,1.509,-2.1),(.087,1.535,-1.922),.017,.026,ivory,.026,True)
    b.cone('jaw',(0,1.349,-1.99),(0,1.244,-2.288),.064,.044,'b69188',.035)
    b.cone('tail1',(0,1.73,.72),(0,1.62,.96),.133,.078,dusk,.085)
    def paint(p,n,c):
        x,y,z = p.T
        wave = np.sin(32*z+16*y+2*np.sin(19*x))*np.sin(59*x-y*24)
        mask = np.minimum(np.clip((y-1.43)*3.9,0,1),np.clip(n[:,1]+.47,0,1))
        mix = (.83*mask)[:,None]
        c = c*(1-mix)+col(dusk)*mix
        c += (mask*np.clip((wave-.72)*3.5,0,1))[:,None]*col('ba9ac1')
        c *= (.89+.11*wave)[:,None]
        return c
    m.fuse(.0135,20400,PEARL,.042,paint)
    eyes(m,(.128,1.44,-2.054),.046,'653d34')
    for j in range(24):
        a = tau*j/24
        p = V(.069*cos(a),1.235+.044*sin(a),-2.206+.118*sin(a))
        m.strand('jaw',[p,p+V(0,-.056,-.016),p+V(.01*cos(a),-.116-.043*cos(a*4),-.008)],
                 [.011,.008,.002],['bb8a76','f6d7b4','fff1ce'],PEARL,5)
    # Fan skirts wrap back over the radial gills. The rim is continuous.
    def crown(bone, center, radius, h, petals, lean=0.):
        def fan(a,t):
            u = min(t/.8,1)
            lobe = sin(petals*a+u*1.1)
            r = (.184+.802*u**2.14 if t<=.8 else .988*(1-(t-.8)*4.998))
            r *= 1+.107*lobe+.037*sin(9*a+1.3)+.013*sin(47*a)
            y = .886*sin(u*1.937)+u*(.091*lobe+.041*sin(8*a)+.015*cos(57*a))
            if t>.8:
                y = y*r+.902*(1-r)+.147*(1-r*r)+.063
            pt = V(radius[0]*cos(a)*r,h*y,radius[1]*sin(a)*r+lean*h*u*u)+center
            color = tint('c7a5b7','733865',u)
            if t>=.72: color = tint('56b6cd','ae82af',(t-.72)*9)
            if t>.81: color = tint('962549','571b3a',(t-.81)*5)
            return pt,color
        m.ring(bone,22,80,fan,WINE,True)
        for i in range(petals*4):
            a = tau*(i+m.rng.uniform(-.25,.25))/(petals*4)
            start = fan(a,.755)[0]
            m.drop(bone,start,h*m.rng.uniform(.13,.39),.023 if h>.4 else .013)
    crown('fan',V(0,1.74,-.4),(.6,.72),.98,5,-.34)
    crown('fan',V(0,1.78,.0),(.7,.68),.74,4,-.05)
    crown('fan',V(0,1.77,.38),(.5,.6),.5,5,.3)
    crown('tail2',V(0,1.544,.979),(.222,.25),.186,3)


def cinderling(m):
    b = m.skin
    hide, ash, bone = '392937','1d1922','5c4645'
    m.bone('body',None,(0,.245,.023))
    m.bone('chest','body',(0,.307,-.078))
    m.bone('neck','chest',(0,.353,-.118))
    m.bone('head','neck',(0,.373,-.157))
    m.bone('collar','head',(0,.38,-.167))
    m.chain('tail','body',[(0,.242,.089),(0,.222,.216),(0,.219,.332)])
    hind = [(.057,.233,.019),(.082,.153,-.067),(.084,.08,.033),(.084,.029,-.019)]
    arm = [(.061,.307,-.083),(.098,.237,-.059),(.092,.256,-.151)]
    legs(m,arm,hind)
    b.ball('chest',(0,.306,-.073),(.075,.077,.103),hide,.031,rot=-.6)
    b.ball('body',(0,.251,.017),(.088,.075,.132),hide,.033)
    b.cone('neck',(0,.305,-.07),(0,.377,-.164),.059,.048,ash,.021)
    b.ball('head',(0,.381,-.196),(.064,.054,.089),hide,.026)
    b.cone('head',(0,.391,-.229),(0,.373,-.27),.045,.031,bone,.012)
    b.cone('head',(.031,.423,-.25),(.041,.422,-.158),.011,.019,bone,.009,True)
    b.ball('h*1',(.063,.22,.012),(.055,.062,.086),hide,.022,True)
    limb(b,'h*',hind,[.049,.026,.015,.012],hide)
    limb(b,'f*',arm,[.025,.014,.011],hide)
    b.ball('f*3',(.092,.248,-.158),(.017,.015,.022),bone,.008,True)
    b.ball('h*4',(.084,.024,-.03),(.029,.019,.042),ash,.009,True)
    for j in [-1,0,1]:
        b.cone('h*4',(.084+j*.013,.02,-.036),(.084+j*.041,.011,-.104+j*j*.023),.014,.009,bone,.007,True)
    tail = [(0,.249,.063),(0,.222,.216),(0,.219,.332),(0,.252,.471)]
    limb(b,'tail',tail,[.066,.038,.021,.002],hide)
    m.fuse(.0033,10900,COAL,.009)
    for x,y,z,r in [(.048,.398,-.245,.011),(.06,.397,-.219,.007),(.054,.382,-.23,.006)]:
        eyes(m,(x,y,z),r,'d3590f',(.71,.07,-.71))
    # An upper hook and two hinged half mandibles.
    m.strand('head',[(0,.399,-.248),(0,.383,-.292),(0,.352,-.323),(0,.331,-.324)],
             [.032,.024,.011,.001],[bone,'77605b','453438','c69f77'],ENAMEL,12)
    for s,k in sides:
        m.bone('jaw'+s,'head',(k*.032,.362,-.205))
        m.strand('jaw'+s,[(.035*k,.359,-.21),(.029*k,.345,-.263),(.007*k,.348,-.315)],
                 [.019,.018,.002],[ash,bone,'bb8663'],ENAMEL,10)
        for j in [-1,0,1]:
            x = k*(.084+.041*j)
            z = -.104+.023*j*j
            m.strand('h'+s+'4',[(x,.013,z),(x+k*j*.004,.014,z-.014),(x+k*j*.009,.002,z-.028)],
                     [.01,.007,.0005],bone,ENAMEL)
            x = k*(.092+.012*j)
            m.strand('f'+s+'3',[(x,.253,-.154),(x+k*.005*j,.243,-.183),(x+k*.007*j,.22,-.192),(x,.207,-.187)],
                     [.007,.006,.003,.0005],[hide,bone,bone,'bf9d78'],ENAMEL)
    for i in range(12):
        t = i/12
        z = -.093+.505*t
        y = np.interp(z,[-.093,.032,.15,.28,.412],[.381,.326,.288,.244,.245])
        m.strand('chest' if i<3 else 'body' if i<5 else 'tail'+str(1+(i-5)//3),
                 [(0,y-.013,z),(0,y+.007,z+.012),(0,y+.014,z+.039)],
                 [.018*(1-t*.68),.013*(1-t*.68),.0003],[hide,'a05237','e77835'],ENAMEL)
    def collar(a,t):
        r = (.04+.111*t)*(1+.079*sin(7*a+.62*t)+.036*sin(15*a)+.018*sin(42*a))
        return V(cos(a)*r,.38+sin(a)*r*.86,-.167+sin(a)*r*.44+.009*sin(pi*t)-.018*t+.004*t*sin(39*a)),tint('ff661c','95061d',min(1,t*1.5))
    m.ring('collar',10,112,collar,GILL,True)

def ambermaw(m):
    b = m.skin
    bark, flank, toe = '392b2b','4b3833','927258'
    m.bone('body',None,(0,.906,.41))
    m.bone('chest','body',(0,1.01,-.328))
    m.bone('neck','chest',(0,1.12,-.67))
    m.bone('head','neck',(0,1.032,-.985))
    m.bone('jaw','head',(0,.892,-1.152))
    m.chain('tail','body',[(0,1.034,.841),(0,.94,1.04),(0,.727,1.18)])
    front = [(.416,1.015,-.387),(.486,.592,-.209),(.512,.188,-.524)]
    rear = [(.353,.912,.583),(.412,.53,.387),(.421,.177,.69)]
    legs(m,front,rear)
    b.ball('chest',(0,1.035,-.308),(.585,.574,.724),bark,.156)
    b.ball('body',(0,.983,.398),(.508,.444,.703),flank,.15)
    b.cone('chest',(0,.842,-.26),(0,.889,.44),.362,.316,'55403b',.142)
    b.cone('neck',(0,1.137,-.48),(0,1.06,-1.088),.444,.281,bark,.14)
    for leg,pts,rs in [('f',front,[.308,.206,.187]),('h',rear,[.262,.177,.158])]:
        limb(b,leg+'*',pts,rs,bark)
        x,y,z = pts[2]
        b.ball(leg+'*3',(x,.123,z-.053),(.218,.165,.251),flank,.063,True)
        for j in (-1.5,-.5,.5,1.5):
            b.cone(leg+'*3',(x+.078*j,.13,z-.116),(x+.108*j,.035,z-.283+.031*j*j),.062,.064,toe,.019,True)
        for j in [-1,0,1]:
            b.cone(leg+'*1',(.235+pts[0][0],pts[0][1]+.053,pts[0][2]+j*.123),
                   (pts[1][0]+.145,.545,pts[1][2]+.093*j),.078,.049,flank,.052,True)
    b.block('body',(0,-.111,0),(1.15,.111,1.5),bark,.01,.006,cut=True)
    b.ball('head',(0,1.003,-1.154),(.336,.314,.381),flank,.095)
    b.cone('head',(0,1.051,-1.203),(0,.895,-1.494),.264,.162,flank,.101)
    b.cone('head',(.204,1.17,-1.433),(.315,1.19,-1.028),.059,.086,bark,.048,True)
    b.ball('head',(.308,1.092,-1.272),(.067,.066,.073),bark,.021,True,cut=True)
    b.ball('head',(0,.858,-1.48),(.373,.113,.263),toe,.045)
    for j in range(5):
        b.cone('head',(.047*j,.999,-1.48),(.077*j,.805,-1.714+.01*j*j),.061,.059,'b89369',.012,True)
    b.cone('tail1',(0,1.01,.752),(0,.94,1.04),.276,.189,bark,.09)
    b.cone('tail2',(0,.94,1.04),(0,.727,1.18),.189,.128,flank,.07)
    b.cone('tail3',(0,.727,1.18),(0,.476,1.25),.128,.034,bark,.05)
    m.fuse(.014,23800,BARK,.061)
    j = Body()
    j.ball('jaw',(0,.755,-1.392),(.296,.093,.304),'695246',.028)
    j.cone('jaw',(0,.776,-1.095),(0,.747,-1.428),.135,.089,bark,.051)
    m.fuse(.011,1250,BARK,.031,body=j)
    eyes(m,(.3,1.068,-1.269),.034,'b45116')
    for prefix,(x,y,z) in [('f',front[2]),('h',rear[2])]:
        for s,k in sides:
            for j in (-1.5,-.5,.5,1.5):
                p = V(k*(x+.108*j),.05,z-.3+.031*j*j)
                m.strand(prefix+s+'3',[p+V(0,.035,.05),p+V(k*.008*j,.02,-.02),p+V(k*.014*j,-.022,-.07)],
                         [.05,.048,.012],['59432f','8b6b48','c2a27a'],ENAMEL,9)
    # Accumulated resin over broad overlapping scales, each bonded to its own joint.
    shells = [('tail3',.63,1.168,.169,.225,.22,-.15),('tail2',.82,1.038,.255,.249,.271,-.13),
              ('body',.999,.708,.557,.422,.522,-.17),('body',1.061,.377,.602,.454,.507,-.12),
              ('body',1.097,.069,.665,.516,.495,-.08),
              ('chest',1.138,-.294,.754,.56,.651,.018),
              ('neck',1.227,-.792,.538,.358,.474,.36),
              ('head',1.231,-1.198,.377,.235,.499,.367)]
    for idx,(joint,y,z,w,h,length,pitch) in enumerate(shells):
        def plate(a,t):
            fold = sin(a*7+idx*2)+.52*sin(a*13+idx)+.31*sin(a*21)
            u = t*1.64+.001
            r = sin(u)*(1+.049*fold*t)
            if t>.92: r -= 2.77*(t-.92)
            return (V(w*r*cos(a),y+h*cos(u)+r*length*sin(a)*pitch+.084*h*t*fold+
                      .038*h*sin(11*a+8*t)*t, z+length*sin(a)*r),
                    tint('63260d','fa8d13',.22+.68*t**3+.085*fold))
        m.ring(joint,13,64,plate,RESIN,False)
        # Impressions of trapped leaves and bones on the surface of the amber.
        if joint in ('chest','body'):
            for side in (0,pi):
                def embed(a,t):
                    return plate(a,t)[0]+V(.006*cos(side),.005,.0)
                az = side+.12*sin(2*idx+1)
                def stem(x,t,length,width,pigment):
                    line = [embed(az+x*j/4,t+length*j/4) for j in range(5)]
                    m.strand(joint,line,[.004,width*.7,width,width*.61,.0015],pigment,INCLUSION,6)
                stem(-.26,.616,.205,.007,'804317')
                for k in range(3):
                    stem(.13+.08*k,.606+.059*k,.104-.034*k,.021,'a1370e')
                    stem(-.212,.593+.057*k,.021,.018,'bc4b13')
                if joint=='chest':
                    path = [embed(az-.57+.181*t,.59+.235*t*t) for t in np.linspace(0,1,8)]
                    m.strand(joint,path,[.018,.013,.01,.009,.009,.008,.007,.003],'d98b3a',INCLUSION,7)
        for a in m.rng.uniform(0,tau,9):
            p = plate(a,12/13)[0]
            h1 = m.rng.uniform(.05,.36)*h
            m.strand(joint,[plate(a,.80)[0],p,p-V(0,h1*.74,0),p-V(0,h1,0)],
                     [.004,.017,.009,.002],['b95910','da7919','ff9d19','ffd474'],DRIP)
    for x in [-.25,-.11,.047,.17]:
        m.drop('head',V(x,.813,-1.694+x*x*1.28),m.rng.uniform(.088,.18),.012)


def drape(m):
    # Ceiling anchor is at y=0. Eight weighted sectors allow a soft perimeter.
    m.bone('body',None,(0,0,0))
    m.bone('head','body',(0,-.118,0))
    for j in range(8):
        a = tau*j/8
        m.bone('rim'+str(j),'body',(.262*cos(a),-.082,.247*sin(a)))
    def skirt(a,t,top=False):
        r = (.073+.799*t)*(1+t*(.043*cos(6*a+1)+.018*sin(17*a)))
        peel = exp(4*(cos(a+.61)-1))
        y = -.195+.091*sin(1.86*t)+t*t*(.052*sin(3*a)+.023*cos(7*a)-.15*peel)
        y += (.115*(1-t**3)+.009 if top else .009*sin(63*a+.7*sin(5*a))*t)
        color = tint('7f1222','be3631',t) if top else tint('692721','f56518',sin(t*pi)**.68)
        return V(r*cos(a),y,.944*r*sin(a)),color
    def mantle(uv):
        w = np.zeros((len(uv),len(m.names)))
        a,t = uv.T
        for j in range(8):
            w[:,2+j] = np.maximum(0,1-np.abs((a*8/tau-j+4)%8-4))*np.clip((t-.175)*2.55,0,1)
        w[:,0] = 1-w.sum(1)
        return w
    m.ring('body',20,160,skirt,GILL,True,mantle)
    m.ring('body',13,128,lambda a,t:skirt(a,t,True),CAP,False,mantle)
    m.oval('head',V(0,-.131,0),V(.186,.087,.186),'46131b',HIDE,32,14)
    m.oval('head',V(0,-.208,0),V(.08,.018,.056),'150b13',EYE,24,9)
    for j in range(16):
        a = tau*j/16
        p = V(.144*cos(a),-.192,.13*sin(a))
        m.oval('head',p,V(.036,.03,.036),'692828',ENAMEL)
        m.oval('head',p-V(0,.018,0),V(.026,.025,.026),'180d14',EYE,12,8)
        m.oval('head',p+V(.009,-.039,-.006),V(.004,.004,.004),'ffe5a8',LIGHT,6,4)
    # Keep the bead threads absolutely vertical at rest, even where the skin ripples.
    for j in range(16):
        a = tau*j/16+.022*sin(7*j)
        p = skirt(a,.438+.118*sin(4*j))[0]
        m.bone('thread'+str(j),'rim'+str(round(j/2)%8),p)
        m.drop('thread'+str(j),p+V(0,.023,0),.38+.598*(.5+.5*sin(j*4.71+.5*j))+.064*cos(j*1.1),.055)

def hushcap(m):
    b = m.skin
    wood, dark, ash, gold = '604437','302322','866448','ffb527'
    m.bone('body',None,(0,.975,.077))
    m.bone('chest','body',(0,1.327,0))
    m.bone('neck','chest',(0,1.633,-.089))
    m.bone('head','neck',(0,1.747,-.116))
    m.bone('hood','chest',(0,1.685,0))
    m.bone('sleeve','chest',(0,1.36,.02))
    arm = [(.364,1.55,0),(.557,1.018,.076),(.694,.506,-.117)]
    hind = [(.158,.946,.066),(.211,.531,-.151),(.232,.145,.085)]
    legs(m,arm,hind)
    b.cone('body',(0,.982,.077),(0,1.367,0),.216,.31,wood,.126)
    b.ball('chest',(0,1.53,.021),(.454,.325,.292),dark,.108)
    b.cone('neck',(0,1.507,0),(0,1.863,-.112),.268,.217,dark,.098)
    b.ball('head',(0,1.753,-.13),(.288,.313,.223),wood,.07)
    for i in range(4):
        x = .06*i
        b.cone('chest',(x,1.019+.023*i,-.101),(x*1.76+.056,1.58,-.239+.028*i),
               .045,.076,wood if i%2 else ash,.031,True)
    b.ball('head',(0,1.775,-.323),(.169,.326,.201),dark,.041,cut=True)
    limb(b,'f*',arm,[.159,.103,.079],wood)
    limb(b,'h*',hind,[.164,.112,.094],wood)
    b.ball('h*3',(.232,.095,-.017),(.136,.104,.189),dark,.049,True)
    b.cone('h*1',(.208,.896,.068),(.251,.57,-.18),.143,.081,dark,.057,True)
    b.cone('h*2',(.244,.52,-.022),(.255,.134,.131),.123,.061,wood,.059,True)
    b.ball('f*3',(.682,.476,-.133),(.109,.123,.113),dark,.044,True)
    for j in range(4):
        x = .68+(j-1.5)*.062
        z = -.16+.035*abs(j-1)
        b.cone('f*3',(x,.459,z),(x+.018*(j-1),.279,z-.063),.047,.034,wood,.021,True)
        b.cone('f*3',(x+.018*(j-1),.279,z-.063),(x+.023*(j-1),.122+.023*abs(j-1),z-.018),
               .033,.015,dark,.017,True)
        b.cone('h*3',(.234+.048*(j-1.5),.101,-.08),(.232+.078*(j-1.5),.044,-.263+.022*(j-1)**2),
               .05,.043,ash,.016,True)
    b.cone('f*3',(.607,.486,-.133),(.51,.361,-.222),.052,.029,wood,.026,True)
    b.block('body',(0,-.09,0),(1,.09,.8),wood,.012,.005,cut=True)
    m.fuse(.0115,21500,BARK,.038)
    # A recessed, wet hollow. Frame the resin lure with bark ridges.
    m.oval('head',V(0,1.746,-.165),V(.169,.291,.091),'130f13',EYE,22,14)
    for s,k in sides:
        for i in range(5):
            p = V(k*(.108+.031*i),1.945,-.307+.015*i)
            m.strand('head',[p,V(k*(.137+.024*i),1.765,-.302+.009*i),
                       V(k*(.073+.028*i),1.488,-.302),V(k*.014,1.265+i*.017,-.286)],
                     [.031,.044,.024,.008],wood if i%2 else dark,BARK,8)
        m.strand('chest',[(k*.102,1.582,-.326),(k*.053,1.462,-.324),(0,1.348,-.329),(0,1.247,-.299)],
                 [.004,.013,.024,.005],gold,LIGHT,9)
        for limb_name,points in [('f',arm),('h',hind)]:
            for j in range(5):
                a = 1.1*j
                offset = V(k*cos(a),0,sin(a))
                for i in range(2):
                    p,q = (V(*p)*V(k,1,1) for p in points[i:i+2])
                    r = .13 if i==0 else .098
                    m.strand(limb_name+s+str(i+1),[p+offset*r*.61,p*.57+q*.43+offset*r,q+offset*.075],
                             [.031,.038,.006],[wood,ash if j%2 else wood,dark],BARK,7)
    m.drop('chest',V(0,1.368,-.346),.078,.021)
    def hood(a,t,top=False):
        torn = .103*sin(a*5)+.062*sin(a*13)+.025*sin(37*a)-.18*exp(58*(cos(a-.17)-1))
        r = (.06+.94*t)*(1+t*t*torn)
        y = 2.044-.348*t**1.5+.256*r*cos(a)-.156*r*sin(a)+.074*sin(4*a)*t
        y += .101*(1-t*t)+.01 if top else .013*sin(56*a)*t
        return V(.743*r*cos(a),y,.636*r*sin(a)),tint('51332a','80382a',t) if top else tint('451c16','cd4a19',t)
    m.ring('hood',14,128,hood,GILL,True)
    m.ring('hood',16,128,lambda a,t:hood(a,t,True),BARK)
    m.oval('hood',V(0,2.091,0),V(.161,.064,.166),wood,BARK)
    # The stump it pretends to be: a sleeve of bark to the ground, with the resin seam down the front
    def sleeve(a,t):
        root = max(0,cos(3.5*a+.9))**2
        r = .385+.035*t+t**5*(.09+.24*root)+.02*sin(a*11+3*t)+.012*sin(a*27-5*t)
        y = 1.36+.3-.93*t+(.05*sin(a*5)+.03*sin(a*13) if t==0 else 0)
        return V(r*cos(a),y,.02+.9*r*sin(a)),tint(dark,wood,.5+.5*sin(a*11+3*t))*(.75+.35*t)
    m.ring('sleeve',14,96,sleeve,BARK,True)
    for turn,first,last,wide in [(-1.571,.0,.74,.03),(-1.47,.22,.5,.014),(-1.68,.4,.62,.012)]:
        line = []
        for t in np.linspace(first,last,9):
            p = sleeve(turn+.07*sin(9*t),t)[0]
            line.append(p+V(0,0,-.004))
        m.strand('sleeve',line,[.004]+[wide*(1+.4*sin(i*2.1)) for i in range(7)]+[.004],gold,LIGHT,8)
    # Imbricated trunk plates with downward torn ends shelter the bent knees.
    for i in range(15):
        a = tau*i/15
        ray = V(cos(a),0,sin(a))
        top = V(.319*ray[0],1.59+.03*cos(3*a),.208*ray[2])
        mid = V(.312*ray[0],1.248,.208*ray[2])
        end = V(.256*ray[0],.962+.088*cos(7*a),.219*ray[2]+.052)
        if sin(a)<-.77: continue
        m.strand('chest',[top+V(0,.1,0),top,mid,end,end-V(0,.07,0)],[.007,.125,.114,.072,.003],
                 [dark,dark,wood,wood,ash],BARK,9)
    for i in range(79):
        a = m.rng.uniform(0,tau)
        t = m.rng.uniform(.14,.85)
        p = hood(a,t,True)[0]
        color = m.rng.choice(['677139','61512d','7e7439','8d4224','ba4823'])
        m.oval('hood',p,V(.089,.021,.083)*m.rng.uniform(.28,.81),str(color),MOSS,7,4)

def build():
    species = [lanternback, cinderling, ambermaw, drape, hushcap]
    names = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for make in species:
        if not names or make.__name__ in names:
            m = Creature(make.__name__)
            make(m)
            m.save()


if __name__ == '__main__':
    build()
