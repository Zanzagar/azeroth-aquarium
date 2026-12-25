"""Original, hand-shaped aquarium residents. X points to the snout and Z to the sky."""
from math import cos, sin, pi, sqrt, exp

# companion/src/renderer/palette.js. GlobalColor 1, 3, 4, 114, 116, 117, 120
# from build 1.60.1.71139. Ink combines the GameFontNormal shadow with
# TankWindow.lua's deep water. Every other pigment is mixed below.
def rgb(n):
    return tuple(((n >> k) & 255) / 255 for k in (16, 8, 0))

gold, white, red, green, violet, orange, blue = map(
    rgb, (0xffd200, 0xffffff, 0xff2020, 0x1eff00, 0xa335ee, 0xff8000, 0x0070dd))
black = rgb(0)
deep = (0.02, 0.1, 0.2)

def mix(a,b,t):
    return tuple(x+(y-x)*t for x,y in zip(a,b))

def ramp(colors,t):
    u = max(0,min(1,t))*(len(colors)-1)
    i = min(len(colors)-2, int(u))
    return mix(colors[i],colors[i+1],u-i)

ink = mix(black,deep,.42)
cream = mix(gold,white,.66)
bronze = mix(orange,deep,.48)
aqua = mix(blue,green,.42)
jade = mix(aqua,white,.35)
mint = mix(jade,white,.56)
wine = mix(mix(red,violet,.26),ink,.55)
ruby = mix(red,wine,.36)
night = mix(mix(blue,violet,.47),ink,.64)
sky = mix(blue,white,.46)
ice = mix(sky,white,.7)

def curve(p,t):
    while len(p)>1:
        p = [mix(a,b,t) for a,b in zip(p,p[1:])]
    return p[0]

def cross(a,b):
    x,y,z=a
    i,j,k=b
    return y*k-z*j,z*i-x*k,x*j-y*i

def unit(v):
    length = sqrt(sum(x*x for x in v))
    return tuple(x / max(length,1.e-10) for x in v)

# Each cross section gives x, elevation, half height and half breadth.
cat = [
    (-.67,.02,.01,.013),(-.60,.02,.081,.051),(-.47,.006,.103,.071),
    (-.29,.005,.154,.117),(-.09,.018,.218,.169),(.12,.018,.27,.223),
    (.35,.012,.296,.287),(.54,.007,.277,.313),(.70,-.009,.232,.292),
    (.83,-.033,.16,.233),(.905,-.057,.088,.15),(.94,-.058,.015,.036)]
fire = [
    (-.625,.022,.016,.018),(-.54,.012,.087,.05),(-.41,.005,.116,.064),
    (-.24,.011,.213,.102),(-.06,.027,.318,.145),(.13,.041,.374,.183),
    (.30,.036,.388,.201),(.49,.02,.349,.192),(.64,.006,.271,.169),
    (.755,-.014,.172,.128),(.82,-.018,.105,.095),(.905,-.003,.038,.035)]
eel = [
    (-1.04,-.012,.003,.003),(-.98,-.055,.017,.016),(-.91,-.079,.035,.03),
    (-.81,-.065,.048,.039),(-.665,.041,.058,.048),(-.5,.123,.07,.057),
    (-.39,.121,.078,.065),(-.24,.052,.084,.07),(-.08,-.066,.087,.074),
    (.10,-.13,.092,.079),(.24,-.118,.101,.085),(.39,-.055,.11,.094),
    (.55,.037,.124,.11),(.675,.083,.151,.14),(.78,.09,.16,.147),
    (.87,.084,.125,.126),(.96,.065,.076,.078),(1.018,.062,.024,.021)]

# Additional catalog shapes. Swimming directions share the same +X nose.
small = [(-.59,.025,.009,.01),(-.515,.022,.075,.055),(-.36,.015,.12,.09),
    (-.14,.015,.202,.127),(.12,.021,.24,.158),(.34,.02,.225,.163),
    (.51,.004,.16,.14),(.62,-.016,.083,.092),(.669,-.019,.014,.018)]
rounder = [(-.59,.025,.009,.01),(-.515,.022,.075,.055),(-.36,-.021,.167,.138),
    (-.14,-.064,.338,.257),(.12,-.068,.388,.303),(.34,-.043,.318,.257),
    (.51,-.018,.194,.17),(.62,-.016,.083,.092),(.669,-.019,.014,.018)]
winter = [(-.87,.08,.01,.008),(-.79,.085,.064,.061),(-.62,.084,.129,.113),
    (-.41,.074,.173,.149),(-.15,.041,.189,.176),(.007,.03,.191,.19),(.052,.024,.159,.163),
    (.10,.019,.167,.18),(.218,.006,.177,.17),(.326,-.009,.117,.113),(.40,-.01,.047,.054)]
claw = [(-.66,-.061,.014,.013),(-.59,-.048,.075,.083),(-.44,-.015,.10,.12),
    (-.27,.0,.12,.135),(-.14,.015,.143,.152),(.056,.034,.182,.183),
    (.221,.034,.171,.155),(.326,.019,.118,.12),(.427,.038,.022,.025)]


# The new five have independent section curves, not scaled copies of a base mesh.
# The plate bearer has a deep chest and vertical chin. The moon fin is laterally
# compressed, the albacore fusiform, the veil fish short-bodied. The flatfish's
# thickness is in its local Y axis. Its decorated upper side faces the viewer.
armor=[(-.675,0,.014,.018),(-.576,.007,.085,.073),(-.426,.012,.155,.113),
    (-.23,.026,.298,.19),(.03,.042,.385,.257),(.26,.048,.4,.28),
    (.48,.022,.355,.263),(.614,-.007,.267,.221),(.755,-.07,.184,.18),
    (.811,-.108,.097,.113),(.828,-.137,.02,.03)]
lunar=[(-.635,.026,.011,.012),(-.503,.031,.085,.068),(-.34,.047,.136,.084),
    (-.189,.066,.24,.132),(.023,.071,.333,.172),(.214,.06,.347,.191),
    (.378,.041,.28,.167),(.527,.006,.204,.139),(.671,-.032,.133,.113),
    (.745,-.049,.07,.062),(.808,-.03,.011,.018)]
tuna=[(-.714,.019,.009,.01),(-.616,.023,.048,.043),(-.458,.038,.081,.07),
    (-.224,.02,.165,.124),(.087,.017,.232,.187),(.33,.014,.252,.207),
    (.539,.007,.215,.182),(.757,-.003,.136,.137),(.926,-.019,.057,.083),(.987,-.015,.01,.017)]
veil=[(-.35,.012,.012,.011),(-.252,.013,.115,.08),(-.124,.008,.209,.144),
    (.052,.014,.279,.18),(.23,.01,.303,.216),(.37,.002,.255,.202),
    (.495,-.012,.189,.164),(.573,-.018,.121,.124),(.605,-.015,.023,.034)]
sole=[(-.65,-.008,.013,.013),(-.56,-.018,.106,.05),(-.39,-.012,.19,.065),
    (-.23,-.01,.30,.094),(.018,.008,.389,.113),(.221,.005,.37,.12),
    (.449,.005,.278,.107),(.636,.002,.177,.088),(.749,-.017,.106,.078),
    (.838,-.009,.039,.034),(.856,-.02,.016,.014)]
def sculpt(item):
    stations = {6308:cat,6359:fire,13757:eel,6291:small,6643:rounder,13755:winter,13888:claw,13890:armor,13759:lunar,6361:tuna,251524:veil,8959:sole}[item]
    verts, faces, colors = [], [], []
    def pt(p,c):
        verts.append(tuple(p))
        colors.append(tuple(c))
        return len(verts)-1

    def bridge(a,b,closed=True,flip=False):
        for i in range(0 if closed else 1,len(a)):
            q = (a[i-1],a[i],b[i],b[i-1])
            faces.append(q[::-1] if flip else q)

    def cap(row,point,c,flip=False):
        m=pt(point,c)
        for i in range(len(row)):
            q=(row[i-1],row[i],m)
            faces.append(q[::-1] if flip else q)

    def section(x):
        for i in range(len(stations)-1):
            if x<=stations[i+1][0]: break
        a,b=stations[i:i+2]
        left=stations[max(0,i-1)]
        right=stations[min(len(stations)-1,i+2)]
        dx=b[0]-a[0]
        u=max(0,min(1,(x-a[0])/dx))
        return tuple(a[j]+(b[j]-a[j])*u*u*(3-2*u)
            +dx*u*(1-u)*((1-u)*(b[j]-left[j])/(b[0]-left[0])
                         -u*(right[j]-a[j])/(right[0]-a[0])) for j in (1,2,3))

    def flank(x,f,s,extra=0):
        z,h,w=section(x)
        return (x,s*(w*sqrt(max(0,1-f*f))+extra),z+h*f)

    def tube(points,radii,dyes,n=6):
        n *= 3
        # Parallel transport keeps the ridges from twisting at vertical tangents.
        u=(0,1,0)
        for i,p in enumerate(points):
            t=i/(len(points)-1)
            d=unit([b-a for a,b in zip(points[max(0,i-1)],points[min(len(points)-1,i+1)])])
            v=unit(cross(d,u))
            u=cross(v,d)
            q=t*(len(radii)-1)
            k=min(len(radii)-2,int(q))
            r=radii[k]+(radii[k+1]-radii[k])*(q-k)
            row=[]
            for j in range(n):
                a=2*pi*j/n
                row.append(pt(tuple(x+r*(b*cos(a)+c*sin(a)) for x,b,c in zip(p,u,v)),ramp(dyes,t)))
            if i: bridge(prev,row)
            else: cap(row,p,dyes[0],True)
            prev=row
        cap(prev,points[-1],dyes[-1])

    def stroke(points,radii,dyes,n=6,steps=12):
        steps *= 2
        tube([curve(points,i/steps) for i in range(steps+1)],radii,dyes,n)

    def medallion(x,y,z,s,r,rows,n=20,aspect=1):
        n *= 3
        # Incised edge, enamel iris and convex pupil in one continuous relief.
        for i,(radius,depth,paint) in enumerate(rows):
            ring=[]
            for j in range(n):
                a=2*pi*j/n
                dye=mix(*paint,(sin(a)+1)*.5) if isinstance(paint[0],tuple) else paint
                ring.append(pt((x+cos(a)*r*radius,s*(y+depth*r),z+sin(a)*r*radius*aspect),dye))
            if i: bridge(prev,ring,True,s>0)
            prev=ring
        cap(prev,(x,s*(y+(rows[-1][1]+.02)*r),z),rows[-1][2],s>0)

    def eyes(x,z,r,iris,firelight):
        mid,h,w=section(x)
        y=w*sqrt(1-((z-mid)/h)**2)+.019
        for s in [-1,1]:
            medallion(x,y,z,s,r,[
                (1.15,-.68,ink),(1.14,-.08,(bronze,firelight)),(1.08,.03,(firelight,cream)),
                (.98,.12,ink),(.89,.16,ink),(.85,.19,(firelight,iris)),(.71,.25,(cream,iris)),
                (.615,.28,ink),(.53,.325,ink),(.33,.36,ink)])
            for dx,dz,r0,c in [(-.235,.34,.205,white),(.18,.16,.081,white),(.38,-.42,.082,firelight)]:
                medallion(x+dx*r,y+.385*r,z+dz*r,s,r*r0,[(1,0,c),(.68,.15,c)],10)

    def ribbon(path,s,shade,offset=.005):
        # Paired edges of painted strokes on the curved flank.
        for i,(x,f,width) in enumerate(path):
            row=[pt(flank(x,f+e*width,s,offset),ramp(shade,i/(len(path)-1))) for e in [-1,1]]
            if i: bridge(prev,row,False,s<0)
            prev=row

    def spot(x,f,s,rx,rf,dye,ang=0):
        ring=[]
        for i in range(24):
            a=i*pi/12
            ring.append(pt(flank(x+rx*(cos(a)+ang*sin(a)),f+rf*sin(a),s,.009),dye))
        cap(ring,flank(x,f,s,.012),mix(dye,white,.15),s>0)

    def fan(root1,root2,tips,dyes,rib,bow=(0,0,0),flip=False):
        # Curved rays extend beyond the sail. The web scallops between them.
        prev=None
        for i in range(2*len(tips)-1):
            t=i/(2*len(tips)-2)
            base=mix(root1,root2,t)
            tip=tips[i//2] if i%2==0 else mix(base,mix(tips[i//2],tips[i//2+1],.5),.84)
            beam=[]
            row=[]
            for j in range(18):
                f=j/17
                p=tuple(a+4*f*(1-f)*b for a,b in zip(mix(base,tip,f),bow))
                beam.append(p)
                c=ramp(dyes,f)
                row.append(pt(p,mix(c,rib,.22) if i%2==0 else c))
            if prev: bridge(prev,row,False,flip)
            prev=row
            if i%2==0:
                tube(beam,[.0075,.005,.0013],[dyes[0],rib,dyes[-1]],4)

    if stations is armor:
        skin=[bronze,cream,mix(aqua,deep,.55),deep,night,deep,aqua,jade,ice]
    elif stations is lunar:
        skin=[ice,sky,mix(blue,violet,.6),night,mix(night,ink,.4),night,violet,sky,mint]
    elif stations is tuna:
        skin=[white,ice,mint,ice,sky,blue,deep,night,aqua]
    elif stations is veil:
        skin=[cream,ice,cream,gold,orange,mix(red,orange,.38),ruby,wine,gold]
    elif stations is sole:
        skin=[cream,bronze,mix(gold,bronze,.57),mix(aqua,bronze,.65),mix(aqua,deep,.54),deep,bronze,gold,cream]
    elif item in (6291,6643):
        skin=[cream,ice,white,mint,jade,aqua,blue,night,sky]
    elif item==13755:
        skin=[mint,ice,mint,sky,blue,mix(blue,violet,.65),night,sky,mint]
    elif item==13888:
        skin=[cream,orange,red,ruby,wine,night,wine,ruby,orange]
    elif stations is cat:
        skin=[cream,mix(bronze,cream,.65),mix(jade,cream,.48),aqua,
              mix(aqua,deep,.25),mix(aqua,deep,.47),mix(aqua,deep,.73),deep,bronze]
    elif stations is fire:
        skin=[cream, gold, orange, mix(red,orange,.7),mix(red,orange,.44),red,ruby,wine,orange]
    else:
        skin=[ice,sky,mix(blue,violet,.25),blue,mix(blue,night,.55),night,night,mix(night,violet,.5),sky]

    # Rounded cross sections and a soft transition from the back to the jaw.
    xs=[]
    for a,b in zip(stations,stations[1:]):
        xs.extend(a[0]+(b[0]-a[0])*j/4 for j in range(4))
    xs.append(stations[-1][0])
    # Preserve the original marking stations while refining the loft.
    dense = [a+(b-a)*j/4 for a,b in zip(xs,xs[1:]) for j in range(4)]+[xs[-1]]
    for i,x in enumerate(dense):
        z,h,w=section(x)
        row=[]
        for j in range(72):
            a=j*2*pi/72
            f=sin(a)
            dye=ramp(skin,.5+.5*f)
            cheek=exp(-((x-(.78 if stations is eel else .57))/.17)**2 - ((f+.23)/.4)**2)
            dye=mix(dye, cream if stations is not eel else violet,.31*cheek)
            row.append(pt((x,w*cos(a),z+h*f),dye))
        if i: bridge(prev,row)
        else: cap(row,(x-.004,0,z),skin[3],True)
        prev=row
    cap(prev,(x+.005,0,z),skin[3])

    # The fan shapes below run from the leading spine to the trailing ray.
    if stations is armor:
        brass=[night,deep,bronze,orange,gold,cream]
        fan((-.54,0,.05),(-.54,0,-.055),[(-.95,0,.238),(-.874,0,.131),
            (-.854,0,.045),(-.84,0,-.038),(-.87,0,-.11),(-.934,0,-.225)], brass,gold)
        # A serrated dorsal crest above nested plates. Each boss is proud of its rim.
        for k in range(5):
            x=.46-.174*k
            z,h,_=section(x)
            fan((x+.075,0,z+.76*h),(x-.158,0,z+.56*h),[
              (x-.01,0,z+h+.099),(x-.094,0,z+h+.207-k*.017),
              (x-.15,0,z+h+.057)],brass,cream)
        for side in (-1,1):
            for j in range(4):
                x=.228-j*.187
                for row in range(2):
                    f=.388-.719*row
                    outline=[(.096,.135),(.076,.424),(-.089,.375),(-.15,.008),(-.08,-.316),(.089,-.27)]
                    rim,bevel=[],[]
                    for k,(dx,dz) in enumerate(outline):
                        rim.append(pt(flank(x+dx,f+dz,side,.006),[bronze,gold,cream,bronze,ink,bronze][k]))
                        bevel.append(pt(flank(x+.87*dx,f+.83*dz,side,.037),[deep,jade,sky,deep,night,deep][k]))
                    bridge(rim,bevel,flip=side>0)
                    cap(bevel,flank(x,f,side,.075),aqua if row==0 else blue,side>0)
                    _,y,z=flank(x,f,side,.077)
                    medallion(x,abs(y),z,side,.024,[(1,0,bronze),(.8,.23,gold),(.5,.45,cream)],7)
            fan(flank(.36,-.28,side),flank(.26,-.52,side),[(.05,.493*side,-.16),
                (.033,.501*side,-.28),(.14,.451*side,-.335),(.24,.312*side,-.351)],brass,cream,flip=side>0)
            # Brow and a pair of backward-curving cheek spines.
            stroke([(.708,side*.14,.113),(.552,side*.257,.213),(.366,side*.261,.246),(.18,side*.271,.315)],
                   [.013,.046,.037,.002],[gold,cream,bronze,gold],8)
            stroke([(.462,side*.217,-.118),(.38,side*.378,-.115),(.133,side*.45,-.011)],
                   [.057,.036,.003],[bronze,cream,gold],7)
        eyes(.569,.043,.092,aqua,orange)
        features=(.409,.657,.828,-.19)
    elif stations is lunar:
        haze=[deep,night,violet,blue,aqua,mint,white]
        fan((-.46,0,.074),(-.46,0,-.026),[(-1.017,0,.517),(-.97,0,.346),(-.889,0,.196),
             (-.799,0,.115),(-.697,0,.032),(-.784,0,-.065),(-.904,0,-.205),(-.953,0,-.47)],haze,mint,(.081,.016,0))
        fan((.339,0,.219),(-.31,0,.109),[(.262,0,.484),(.133,0,.622),(-.084,0,.703),
            (-.307,0,.722),(-.525,0,.678),(-.799,0,.546),(-.542,0,.474),(-.424,0,.39),
            (-.339,0,.247)],haze,ice,(.12,0,.02))
        fan((.017,0,-.165),(-.331,0,-.058),[(-.559,0,-.506),(-.445,0,-.34),(-.41,0,-.185)],haze,mint)
        for side in (-1,1):
            # Two concentric curved strokes describe a crescent on the shoulder.
            for w,c in [(.19,violet),(.131,mint)]:
                ribbon([(.16-.179*sin(pi*t),.759-1.015*t,w*sin(pi*t)**.78+.004)
                        for t in [i/24 for i in range(25)]],side,[sky,c,white,c],.02 if c==mint else .012)
            ribbon([(x,-.342+.127*sin(10*x),.044) for x in xs if -.487<x<.37],side,[aqua,mint,blue,mint])
            for n in range(9):
                x=-.445+n*.083
                f=.237+.304*sin(n*3.61)
                if abs(x-.004)<.09:continue
                spot(x,f,side,.017 if n%3 else .03,.097,mint if n%3 else cream)
                spot(x+.03,.715,side,.012,.051,ice)
            fan(flank(.344,-.14,side),flank(.26,-.355,side),[(.015,.41*side,-.219),
                (-.027,.372*side,-.335),(-.13,.34*side,-.518)],haze,ice,(.04,0,0),side>0)
        eyes(.525,.048,.104,blue,jade)
        features=(.38,.644,.805,-.155)
    elif stations is tuna:
        spectrum=[violet,blue,sky,aqua,jade,gold,orange,ruby]
        fan((-.585,0,.042),(-.585,0,-.014),[(-.986,0,.42),(-.956,0,.315),(-.881,0,.178),
            (-.806,0,.079),(-.78,0,.022),(-.806,0,-.047),(-.881,0,-.134),(-.954,0,-.273),
            (-.986,0,-.374)],spectrum,cream,(.016,0,0))
        fan((.255,0,.203),(-.205,0,.117),[(.13,0,.405),(-.014,0,.486),
             (-.111,0,.342),(-.231,0,.238),(-.278,0,.191)],spectrum,white,(.049,0,.007))
        for up in (-1,1):
            for j in range(5):
                x=-.186-.089*j
                z,h,_=section(x)
                fan((x+.01,0,z+up*.77*h),(x-.07,0,z+up*.74*h),
                   [(x-.094,0,z+up*(h+.105-j*.012)),(x-.082,0,z+up*(h+.021))],[deep,gold,orange],gold)
        for side in (-1,1):
            ribbon([(x,.12+.148*sin(5*x),.175) for x in xs if -.616<x<.54],side,spectrum)
            ribbon([(x,-.124+.132*sin(5*x),.046) for x in xs if -.616<x<.48],side,[ice,white,gold])
            for n in range(8):
                x=-.457+n*.108
                ribbon([(x-.047*t,.9-.49*t,.037*sin(pi*t)+.005) for t in [i/8 for i in range(9)]],
                       side,[night,sky,jade])
            fan(flank(.483,-.159,side),flank(.38,-.341,side),[(-.322,.495*side,-.155),
                 (-.173,.458*side,-.205),(.033,.384*side,-.253),(.159,.315*side,-.245)],
                 spectrum,ice,(.091,side*.027,-.016),side>0)
        eyes(.674,.031,.078,blue,cream)
        features=(.552,.81,.984,-.12)
    elif stations is veil:
        silk=[ruby,wine,violet,mix(red,white,.39),orange,gold,cream]
        # Caudal lobes occupy different planes. The membranes billow independently.
        for side in (-1,1):
            fan((-.207,side*.012,.067),(-.231,side*.013,-.065),[
                 (-.632,.13*side,.439),(-.978,.26*side,.528),(-.902,.281*side,.336),
                 (-1.001,.344*side,.162),(-.87,.34*side,.016),(-.963,.274*side,-.192),
                 (-.82,.222*side,-.318),(-.953,.166*side,-.483),(-.561,.104*side,-.388)],
                 silk,cream,(.061,.074*side,.048),side>0)
            fan(flank(.177,-.22,side),flank(.102,-.34,side),[(-.32,.492*side,-.253),
                (-.342,.449*side,-.405),(-.285,.382*side,-.527),(-.116,.29*side,-.408)],
                silk,cream,(.032,0,-.032),side>0)
            for x,f,size in [(-.128,.3,.068),(.065,.55,.08),(.212,.337,.043),(.013,-.104,.061),(-.16,-.29,.042)]:
                spot(x,f,side,size,size*3.75,cream)
                spot(x,f,side,size*.48,size*1.87,ruby)
            stroke([(.107,.047*side,.26),(.097,.105*side,.576),(-.104,.18*side,.676),
                    (-.178,.174*side,.508),(-.089,.17*side,.467)],[.017,.012,.008],[orange,cream,gold])
            medallion(-.089,.17,.467,side,.045,[(1,-.63,orange),(1,.12,gold),(.644,.48,cream)],12)
        fan((.173,0,.218),(-.176,0,.113),[(.015,0,.411),(-.197,0,.445),
            (-.41,0,.346),(-.331,0,.239)],silk,gold)
        eyes(.369,.053,.123,violet,gold)
        features=(.202,.476,.604,-.169)
    elif stations is sole:
        flake=[deep,bronze,gold,cream]
        for up in (-1,1):
            roots=[.578-i*.07 for i in range(16)]
            for i,x in enumerate(roots):
                z,h,_=section(x)
                fan((x+.028,0,z+.76*h*up),(x-.1,0,z+.7*h*up),
                    [(x-.051,0,z+up*(h+.112+.07*sin(i*pi/15)**2)),(x-.081,0,z+up*(h+.058))],
                    flake,jade,(.01,0,0))
        fan((-.488,0,.059),(-.496,0,-.086),[(-.74,0,.156),(-.825,0,.138),
            (-.887,0,.026),(-.888,0,-.04),(-.836,0,-.124),(-.734,0,-.169)],flake,gold)
        # Both eyes on the pigmented side of the broad, pancake-thin body.
        for side in (-1,1):
            ribbon([(x,.094+.112*sin(8*x),.042) for x in xs if -.54<x<.486],side,[cream,gold,jade])
            for i in range(16):
                x=-.461+(i//2)*.116
                f=(-1)**i*(.39+.235*sin(2.66*i))
                spot(x,f,side,.041,.148,deep if i%3 else gold)
                spot(x,f,side,.017,.076,mint if i%3 else cream)
            fan(flank(.341,-.223,side),flank(.273,-.31,side),[(.094,.249*side,-.114),
                (.041,.243*side,-.165),(.139,.201*side,-.236)],flake,cream,flip=side>0)
        for x,z,r in [(.548,.122,.078),(.635,-.024,.071)]:
            medallion(x,.103,z,-1,r,[(1.2,-.75,bronze),(1.13,0,gold),(.96,.13,ink),(.83,.21,jade),(.57,.32,ink)],16)
            medallion(x-.014,.135,z+.021,-1,r*.235,[(1,0,ice),(.71,.13,white)],8)
        features=(.426,.703,.849,-.112)
    elif item in (6291,6643):
        big=item==6643
        # A forked lemon tail and a repeating blue-and-gold diamond pattern unite both variants.
        sun=[deep,aqua,gold,orange,cream]
        fan((-.46,0,.055),(-.46,0,-.025),[(-.872,0,.316),(-.846,0,.226),(-.786,0,.138),
            (-.697,0,.053),(-.662,0,.014),(-.725,0,-.054),(-.803,0,-.119),(-.867,0,-.233)],sun,cream,(0,.022,0))
        lift=.045 if big else 0
        fan((.235,0,.19+lift),(-.229,0,.105+lift),[(.116,0,.397+lift),(-.13,0,.43+lift),
           (-.208,0,.373+lift),(-.324,0,.306+lift),(-.39,0,.236+lift)],sun,cream)
        fan((.03,0,-.16-4*lift),(-.28,0,-.07-3*lift),[(-.196,0,-.331-3*lift),(-.308,0,-.275-3*lift),(-.414,0,-.17-3*lift)],sun,gold)
        for s in (-1,1):
            ribbon([(x,.08+.058*cos(x*8),.11) for x in [i/50 for i in range(-26,14)]],s,[gold,cream,white,cream])
            for j in range(6):
                x=.196-j*.121
                f=.439+.08*cos(j*2)
                star=[pt(flank(x+dx,f+dz,s,.012),c) for dx,dz,c in
                     [(-.057,0,aqua),(0,.381,ice),(.05,0,white),(0,-.22,jade)]]
                cap(star,flank(x,f,s,.026),white,s>0)
                spot(x,-.4,s,.024,.074,cream)
            fan(flank(.24,-.16,s),flank(.14,-.36,s),[(-.118,s*(.347+lift),-.138),
               (-.093,s*(.317+lift),-.211),(-.013,s*(.291+lift),-.27)],sun,cream,(.015,s*.05,.012),s>0)
        eyes(.428,.068,.105,blue,gold)
        features=(.271,.509,.664,-.108)
    elif item==13755:
        # Fin skirt on a tapered mantle, eight arms and two longer clubbed tentacles.
        for s in (-1,1):
            fan((-.816,s*.02,.087),(-.214,s*.085,.047),[(-.901,s*.133,.254),(-.772,s*.228,.305),
               (-.644,s*.323,.278),(-.548,s*.378,.206),(-.472,s*.334,.119),(-.404,s*.247,.072)],
                [night,violet,sky,ice],mint,(0,s*.024,.044),s>0)
            for j in range(8):
                spot(-.069-j*.081,.29+.22*sin(j*.86),s,.021,.11,ice)
                spot(-.091-j*.08,-.18+.15*sin(j*.86),s,.015,.091,jade)
            arc=[flank(.022+.004*cos(i*.24),-.89+i*.089,s,.006) for i in range(21)]
            tube(arc,[.006,.014,.006],[violet,ice,blue],6)
            stroke([(.28,s*.08,.006),(.54,s*.208,.254),(.737,s*.264,.272),(.853,s*.25,.082),(.985,s*.201,.215)],
                   [.031,.021,.014,.021,.044,.008],[sky,violet,blue,ice],8,19)
        for j in range(8):
            a=j*pi/4
            c,d=cos(a),sin(a)
            stroke([(.273,.098*c,-.012+.089*d),(.455,.161*c,-.043+.122*d),
              (.588,.208*c,-.24+.23*d),(.675+.09*c,.24*c,-.265+.274*d),
              (.811+.063*c,.156*c,-.152+.225*d),(.83+.066*c,.166*c,-.034+.2*d)],
              [.045,.039,.028,.021,.012,.003],[ice,sky,violet,sky,mint],7,16)
        eyes(.196,.024,.106,violet,mint)
        return verts,faces,colors
    elif item==13888:
        # Armour segments, an articulated tail fan, jointed legs and a pair of two-part pincers.
        for j in range(5):
            x=-.154-.093*j
            mid,h,w0=section(x)
            ring=[(x-.013*cos(a*2),w0*1.015*sin(a),mid+h*1.03*cos(a)) for a in [i*pi/12 for i in range(25)]]
            tube(ring,[.019,.012,.018],[orange,wine,orange],6)
        fan((-.51,-.054,-.055),(-.51,.054,-.055),[(-.763,-.21,-.051),(-.828,-.14,-.101),
              (-.85,-.061,-.142),(-.877,0,-.16),(-.85,.061,-.142),(-.828,.14,-.101),(-.763,.21,-.051)],[wine,ruby,orange,gold],bronze)
        for s in (-1,1):
            for j in range(4):
                x=.155-.091*j
                stroke([(x,s*.09,-.017),(x-.026,s*.223,-.021),(x-.05,s*.27,.013)],
                       [.034,.027,.022],[wine,orange,ruby],7,5)
                stroke([(x-.05,s*.27,.013),(x-.096,s*.313,-.184),(x-.153,s*.293,-.227),
                       (x-.175,s*.275,-.264-.047*sin(j))],[.026,.022,.014,.004],[orange,ruby,wine,orange],6,8)
            for j in range(5):
                spot(.187-.072*j,.513+.09*sin(j),s,.019,.115,orange)
            stroke([(.268,s*.07,.077),(.482,s*.245,.531),(.61,s*.264,.413),(.829,s*.354,.324)],
                   [.021,.013,.006,.002],[ruby,orange,gold],6,17)
            stroke([(.148,s*.10,-.046),(.254,s*.23,-.124),(.29,s*.353,-.145),(.479,s*.343,-.106)],
                   [.059,.065,.053,.052],[ruby,wine,orange],8,10)
            # Raised cutting edge over the thumb, midnight chitin with a red-gold cuff.
            stroke([(.394,s*.339,-.12),(.482,s*.368,-.091),(.619,s*.388,-.071),(.73,s*.39,.046),
                  (.819,s*.371,.066),(.882,s*.343,.024)],[.063,.106,.145,.126,.082,.054,.028,.004],
                  [orange,ruby,wine,night,ink,night],12,18)
            stroke([(.569,s*.366,-.118),(.71,s*.39,-.156),(.818,s*.37,-.147),(.877,s*.334,-.063)],
                   [.079,.058,.031,.003],[wine,night,ink,violet],9,13)
            for j in range(3):
                stroke([(.679+j*.046,s*.38,-.12),(.686+j*.043,s*.38,-.078)],[.021,.002],[night,bronze],5,3)
        eyes(.264,.103,.076,orange,gold)
        return verts,faces,colors
    elif stations is cat:
        sail=[deep, mix(aqua,deep,.28),jade,bronze,gold]
        fan((-.50,0,.04),(-.51,0,-.035),[
            (-1.00,0,.296),(-.979,0,.245),(-.92,0,.16),(-.832,0,.078),(-.77,0,.02),
            (-.838,0,-.055),(-.906,0,-.13),(-.945,0,-.192),(-.953,0,-.234)],sail,cream,(.036,0,.004))
        fan((.30,0,.23),(-.19,0,.126),[
            (.137,0,.53),(.055,0,.474),(-.016,0,.398),(-.088,0,.333),(-.17,0,.276),(-.24,0,.21)],
            sail,gold,(.026,0,.013))
        fan((-.265,0,.12),(-.49,0,.065),[(-.411,0,.235),(-.467,0,.185),(-.531,0,.13)],sail,jade)
        fan((.02,0,-.181),(-.427,0,-.08),[(-.165,0,-.334),(-.247,0,-.301),(-.322,0,-.247),
            (-.386,0,-.2),(-.475,0,-.14)],sail,cream)
        for s in [-1,1]:
            # Brass saddles and a constellation of irregular freckles.
            for i in range(5):
                x=-.475+i*.159
                ribbon([(x-.032*f,f,.10*(f+.1)) for f in [.16,.3,.52,.72,.85,.96]],s,[deep,bronze,gold])
            ribbon([(x,-.075+.072*cos(6*x),.04+.019*sin(9*x)) for x in xs if -.535<x<.392],
                   s,[bronze,gold,cream,bronze])
            for i in range(11):
                x=-.48+.079*i
                spot(x,.18+.112*cos(i*2.6),s,.019+.005*sin(i),.077,cream if i%3==0 else jade)
                if i%2:
                    spot(x+.027,.45+.09*sin(i),s,.011,.047,gold)
                    spot(x-.017,-.28,s,.021,.077,deep)
            fan((.363,s*.23,-.053),(.25,s*.191,-.114),[
                (-.035,s*.416,-.159),(-.058,s*.413,-.216),(-.067,s*.374,-.278),
                (-.057,s*.322,-.319),(-.008,s*.264,-.362)],sail,cream,(.025,s*.028,.007),s>0)
            # A curled moustache, chin streamers and shorter nasal barbels.
            stroke([(.809,s*.182,-.041),(.667,s*.395,-.29),(.25,s*.538,-.36),
                    (.022,s*.45,.036),(-.224,s*.285,-.102)],
                   [.022,.015,.010,.003],[bronze,cream,gold,jade],7,22)
            stroke([(.89,s*.102,-.103),(.955,s*.216,-.27),(.708,s*.336,-.44),(.51,s*.3,-.292)],
                   [.017,.012,.007,.0018],[bronze,cream,gold],6,16)
            stroke([(.875,s*.12,-.008),(1.027,s*.29,.01),(1.007,s*.345,.21),(.887,s*.33,.196)],
                   [.014,.011,.006,.002],[bronze,cream,gold],6,15)
        eyes(.63,.077,.101,aqua,gold)
        features=(.424,.753,.94,-.13)
    elif stations is fire:
        flame=[wine,ruby,red,orange,gold,cream]
        fan((-.445,0,.066),(-.451,0,-.058),[
            (-1.04,0,.376),(-.987,0,.26),(-.885,0,.16),(-.935,0,.128),
            (-.781,0,.052),(-.721,0,0),(-.811,0,-.064),(-.893,0,-.129),(-.904,0,-.198),
            (-1.004,0,-.28)],flame,gold,(.044,0,.014))
        fan((.504,0,.28),(-.382,0,.074),[
            (.417,0,.532),(.256,0,.64),(.074,0,.721),(-.052,0,.646),(-.147,0,.554),
            (-.24,0,.51),(-.329,0,.411),(-.489,0,.381),(-.545,0,.304),(-.566,0,.212)],
            flame,gold,(.047,0,.019))
        fan((.122,0,-.24),(-.321,0,-.1),[(-.352,0,-.486),(-.353,0,-.401),(-.41,0,-.358),
            (-.427,0,-.294),(-.526,0,-.185)],flame,gold,(.031,0,-.018))
        for s in [-1,1]:
            for i in range(5):
                x=-.414+i*.154
                for off,shade,w in [(0,[ruby,wine,ruby],1),(.045,[gold,cream,orange],.43)]:
                    ribbon([(x+off-.107*sin(pi*t),.934-1.35*t,.007+w*.148*sin(pi*t)**.65)
                        for t in [j/13 for j in range(14)]],s,shade,.009 if off else .005)
            for j in range(9):
                x=-.391+.09*j
                spot(x,-.39+.093*cos(.9*j),s,.021,.067,cream,.65)
                if j%2: spot(x,.331,s,.022,.057,gold,.3)
            for j in range(3):
                spot(.524+j*.051,-.183+.044*j,s,.018,.05,cream)
            fan((.368,s*.165,-.056),(.258,s*.158,-.132),[
                (-.086,s*.344,-.025),(-.12,s*.356,-.097),(-.066,s*.365,-.159),
                (-.077,s*.342,-.211),(-.012,s*.312,-.265)],flame,gold,(.016,s*.02,.034),s>0)
            fan((.414,s*.057,-.253),(.26,s*.072,-.293),
                [(.111,s*.179,-.547),(.09,s*.148,-.478),(.072,s*.12,-.414)],flame,gold)
        eyes(.613,.106,.104,ruby,gold)
        features=(.418,.721,.904,-.205)
    else:
        # A continuous folded dorsal veil follows the body's S curve.
        for sign in [-1,1]:
            for i,x in enumerate(xs):
                if x>.642: break
                z,h,w=section(x)
                wave=.84+.16*cos(26*x)
                height=h*wave*(.71 if sign==1 else .38)
                row=[]
                for j in range(6):
                    t=j/5
                    c=ramp([night,violet,blue,sky,ice],t)
                    if i%2: c=mix(c,night,.37*(1-t))
                    row.append(pt((x-t*height*.86,.016*t*sin(17*x),z+sign*(h*.8+t*height)),c))
                if i: bridge(prev,row,False,sign>0)
                prev=row
        for s in [-1,1]:
            # White-hot core along a cobalt lightning flash.
            flashes=[]
            for i in range(8):
                start=-.914+.192*i
                flashes.extend([(start,.05),(start+.085,.36),(start+.07,-.22),(start+.155,.001)])
            for w,dye,o in [(.172,[blue,sky,blue],.005),(.072,[ice,white,ice],.011)]:
                ribbon([(x,f,w) for x,f in flashes],s,dye,o)
            for i in range(14):
                x=-.857+.103*i
                spot(x,-.484+.062*sin(i*2.3),s,.011,.067,sky if i%2 else ice)
                if i%2: spot(x,.56,s,.011,.082,sky)
            fan((.665,s*.121,.018),(.603,s*.09,-.008),
                [(.381,s*.226,.065),(.41,s*.211,.004),(.419,s*.199,-.039),(.434,s*.167,-.094)],
                [night,violet,blue,ice],sky,(.006,s*.018,.017),s>0)
            stroke([(.73,s*.069,.193),(.679,s*.145,.279),(.579,s*.143,.281),(.516,s*.12,.273)],
                   [.018,.013,.003],[night,blue,ice],6,11)
        eyes(.809,.139,.063,blue,ice)
        features=(.694,.856,1.017,-.157)

    g,corner,nose,lip=features
    for s in [-1,1]:
        scale=.59 if stations is eel else 1
        for dx,dye in [(0,ink),(.022*scale,sky if stations is eel else gold)]:
            arc=[flank(g+dx-.052*scale*sin(pi*t),.481-1.065*t,s,.009) for t in [i/12 for i in range(13)]]
            tube(arc,[.002,.011*scale,.003],[dye,dye],5)
        mouth=[flank(corner+(nose-corner)*t,.018*(1-t)+lip*sin(1.6*t),s,.007) for t in [i/11 for i in range(12)]]
        mouth.append((nose+.006,0,mouth[-1][2]))
        tube(mouth,[.004,.011*scale,.009*scale],[ink,ink],6)
    return verts,faces,colors
