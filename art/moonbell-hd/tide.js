// Moonbell Reef. Sculpted in Y-up coordinates with +Z toward the glass.
// A common indexed surface description feeds the live tank and GLB export.
const reefs=(()=>{
const {sin,cos,sqrt,PI,abs,max,min,pow}=Math,T=2*PI;
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k];
const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a],unit=v=>mul(v,1/(Math.hypot(...v)||1));
const hex=n=>typeof n==='number'?[n>>16,(n>>8)&255,n&255]:n;
const blend=(a,b,u)=>add(mul(hex(a),1-u),mul(hex(b),u));
const ramp=(a,b,c,t)=>t<.5?blend(a,b,t*2):blend(b,c,2*t-1);
const rot=([x,y,z],r)=>[x*cos(r)-y*sin(r),x*sin(r)+y*cos(r),z];
const names=['Tide arch','Fan coral','Pearl shell','Lost coffer','Violet crystal','Sea grass','Moon jelly','Basalt shelf','Reef star','Lantern kelp','Feather garden','Sand ripples'];
function build(index){
 const verts=[],indices=[];
 let seed=98171+320*index;
 const rand=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296);
 const sample=arr=>arr[Math.floor(rand()*arr.length)];
 // m = satin, metal, nacre, luminous, cut stone, blade, water glass or seabed.
 function grid(n,h,fn,col,m=0,wrap=false,reverse=false){
  const start=verts.length/10,stride=n+1,points=[];
  for(let j=0;j<=h;j++)for(let i=0;i<=n;i++)points.push(fn(i/n,j/h));
  function tri(a,b,c){
   const v=cross(sub(points[b],points[a]),sub(points[c],points[a]));
   if(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]>1e-22)indices.push(start+a,start+(reverse?c:b),start+(reverse?b:c));
  }
  for(let j=0;j<=h;j++)for(let i=0;i<=n;i++){
    const k=j*stride+i,p=points[k];
    function tangent(jj){
      const off=jj*stride;
      return sub(points[off+(i===n?(wrap?1:n):i+1)],points[off+(i===0?(wrap?n-1:0):i-1)]);
    }
    let ta=tangent(j);
    if(Math.abs(ta[0])+abs(ta[1])+abs(ta[2])<1e-10)ta=tangent(j===h?j-1:j+1);
    const tb=sub(points[j<h?k+stride:k],points[j?k-stride:k]);
    let normal=unit(cross(ta,tb));
    if(Math.hypot(...normal)<.999)normal=[0,1,0];
    if(reverse)normal=mul(normal,-1);
    const c=hex(typeof col==='function'?col(i/n,j/h,p):col);
    verts.push(...p,...normal,c[0]/255,c[1]/255,c[2]/255,m);
    if(i&&j){tri(k-stride-1,k-stride,k);tri(k-stride-1,k,k-1)}
  }
 }
 function oval(p,r,c,m=0,n=16,a=0){
  grid(n,max(5,Math.floor(n*.6)),(u,t)=>{
   const k=sin(PI*t);
   return add(p,rot([r[0]*k*cos(u*T),-r[1]*cos(PI*t),r[2]*k*sin(u*T)],a));
  },c,m,true,true)
 }
 function tube(path,r,c,m=0,n=8,h=14){
  const frames=[];
  let v;
  for(let j=0;j<=h;j++){
    const t=j/h,p=path(t),d=unit(sub(path(min(1,t+.0001)),path(max(0,t-.0001))));
    if(!v)v=abs(d[2])<.92?[0,0,1]:[1,0,0];
    const w=unit(cross(d,v));v=unit(cross(w,d));frames.push([p,v,w]);
  }
  grid(n,h,(u,t)=>{
    const [p,x,y]=frames[Math.round(t*h)],k=typeof r==='function'?r(t):r;
    return add(p,add(mul(x,k*cos(u*T)),mul(y,k*sin(u*T))));
  },c,m,true)
 }
 function line(a,b,r,c,m=0,n=9){tube(t=>add(a,mul(sub(b,a),t)),r,c,m,n,2)}
 function loop(path,r,c,m=0,h=48,n=8){tube(t=>path(T*t),r,c,m,n,h)}
 function arc(p,r,start,end,k,c,m=1,h=36){
  tube(t=>[p[0]+r*cos(start+(end-start)*t),p[1]+r*sin(start+(end-start)*t),p[2]],k,c,m,10,h)
 }
 // Edges are quarter-rounds. Faces can be bent into arch stones and lid slats.
 function block(p,r,bevel,c,m=0,f=a=>a){
  const b=min(bevel,...r.map(k=>k*.94)),inside=r.map(k=>k-b);
  const axis=(u,k)=>u<.5?-inside[k]-b*(1-u*2):inside[k]+b*(u*2-1);
  for(let a=0;a<3;a++)for(const s of [-1,1]){
    grid(7,7,(u,v)=>{
     const q=[];q[a]=s*r[a];q[(a+1)%3]=axis(u,(a+1)%3);q[(a+2)%3]=axis(v,(a+2)%3);
     const w=q.map((x,i)=>max(-inside[i],min(inside[i],x)));
     return f(add(p,add(w,mul(unit(sub(q,w)),b))));
    },c,m,false,s<0)
  }
 }
 function drop(p,r,c,m=3,n=12){oval(p,[r,r,r],c,m,n)}
 const gold=0xed9531,sun=0xffcf5a,cream=0xfff1ae,brass=0xa14f27,blue=0x143158,teal=0x138d91,jade=0x36fada,violet=0x7051e2;
 const metal=(u,v,p)=>ramp(brass,gold,0xffdc78,.54+.28*sin(4*p[1]+1.2*p[0]));
 function petal(p,a,h,w,bend,c,m=5){
   grid(10,11,(u,t)=>{
     const k=sin(t*PI)**.73;
     return add(p,rot([w*cos(T*u)*k,h*t,bend*t*t+w*.28*sin(T*u)*k],a));
   },c,m,true,true)
 }
 function tuft(p,h,c=0x41dec4){
   for(let k=-3;k<=3;k++)petal(add(p,[k*.018,0,0]),k*.33,h*(.62+rand()*.48),h*.104,(rand()-.42)*h,(u,t)=>ramp(0x18215a,teal,c,t));
 }
 function stone(p,r,c,n=14){
   const a=T*rand();
   grid(n,Math.floor(n*.63),(u,t)=>{
     const k=sin(PI*t)**.69*(1+.074*cos(5*u*T+a)+.03*sin(9*u*T+t*9));
     return add(p,[r[0]*k*cos(u*T),-r[1]*cos(t*PI)+.12*r[1]*k*sin(T*u*3+a),r[2]*k*sin(u*T)])
   },(u,t)=>ramp(0x101632,c,blend(c,0x91ffeb,.45),t),0,true,true);
 }
 function star(p,r,a=0){
   // Five ridged rays. The lower surface rests on the sand and the tips turn up.
   for(let i=0;i<5;i++){
    const d=a+T*i/5;
    const at=(x,y,t)=>{
      const u=x+.057*sin(t*5+i)*t,v=t*(.96+.042*sin(i*2))+.049;
      return add(p,mul([u*cos(d)+v*sin(d),y+.07*t**4+.03*sin(3*t),v*cos(d)-u*sin(d)],r))
    };
    const height=t=>.322*(1-t)**.79;
    grid(30,31,(u,t)=>{
      const k=cos(u*T),h=sin(u*T);
      return at(k*.265*(1-t)**.74*(1+.024*cos(46*t)),height(t)*(.396+.42*h+.184*max(0,h)**8),t)
    },(u,t)=>blend(ramp(0xa62250,0xff6250,0xffbb62,t),0xffe7a9,.54*abs(cos(u*T))**7+.12*sin(32*t)**4),0,true);
    for(let k=1;k<=6;k++){
      const t=.16+k*.12;
      drop(at(0,height(t),t),r*(.05-.005*k),cream,2,12);
      for(const side of [-1,1])drop(at(side*.135*(1-t)**.74,height(t)*.786,t-.03),r*(.023-.002*k),0xffb154,1,9)
    }
   }
   oval(add(p,[0,r*.115,0]),[r*.32,r*.188,r*.32],0xf45f49,0,24);
   for(let j=0;j<10;j++)drop(add(p,mul([.134*cos(T*j/10),.314,.134*sin(T*j/10)],r)),.024*r,cream,2,11);
   oval(add(p,[0,r*.323,0]),[r*.092,r*.037,r*.092],0xffbe62,2,18)
 }
 function base(r,plants=true){
   stone([0,.044,-.02],[r,.095,r*.50],0x224364,34);
   for(let j=0;j<24;j++){
    const a=j*2.4,k=r*(.48+.47*rand()),x=k*cos(a),z=k*.52*sin(a);
    stone([x,.047+rand()*.025,z],[.06+rand()*.146,.06+rand()*.077,.072+rand()*.11],sample([0x235072,0x3a7194,0x386883,0x574d8d,0x18868e]),12);
   }
   if(plants)for(const s of [-1,1])tuft([s*r*.91,.088,.015],.205+rand()*.17);
   for(let i=0;i<10;i++)drop([(rand()-.5)*r*1.84,.11+rand()*.08,(rand()-.5)*r],.024+rand()*.018,rand()>.45?0xeafbe0:jade,2,9);
 }
 function arch(){
  const cut=(u,v,[x,y])=>ramp(0x1b3153,0x33768a,0x55b4b7,.45+.18*cos(y*4.8+x*5)+.035*sin(y*23+x*16));
  base(.96,false);
  for(const s of [-1,1]){
   const x=.69*s;
   for(let j=0;j<3;j++)block([x,.44+j*.28,0],[.195,.143,.21],.023,cut);
   for(const [y,w,h] of [[.17,.314,.115],[.32,.264,.055],[1.146,.24,.067],[1.276,.296,.079]]){
    block([x,y,0],[w,h,w*.95],.03,cut);
    block([x,y+h*.58,0],[w+.006,.021,w*.95+.009],.012,metal,1);
   }
   for(const z of [-1,1]){
    block([x,.712,z*.213],[.12,.335,.027],.021,blue);
    for(const j of [-1,1])line([x+.143*j,.377,z*.207],[x+.143*j,1.087,z*.207],.018,gold,1);
    for(const a of [-1,1])tube(t=>[x+.086*a*sin(PI*t),.427+.578*t,.251*z],.014,0x7cdac8,1);
    for(let j=-1;j<=1;j++)oval([x,.717+j*.132,z*.253],[.037,.062,.022],j===0?jade:sun,3,12);
   }
   tuft([x+s*.24,.104,.173],.38);
   for(let i=0;i<4;i++)oval([s*(.445+.144*i),1.355,.161],[.098,.053,.193],i%2?0x0db4a4:0x70cab8,0,14);
  }
  for(let j=0;j<13;j++){
   const a=PI*(j+.5)/13;
   block([0,0,0],[PI/26-.003,j===6?.237:.189,.243],.021,j===6?metal:j%2?0x316075:0x527f95,j===6?1:0,
    ([u,v,z])=>[(.681+v)*cos(a+u),1.33+(.681+v)*sin(a+u),z]);
   if(j!==6)for(const s of [-1,1])oval([.704*cos(a),1.33+.704*sin(a),s*.249],[.033,.068,.021],j%2?0x4decca:0xfad268,1,12,a-PI/2);
  }
  for(const z of [-.249,.249]){
   for(const r of [.498,.835])arc([0,1.33,z],r,0,PI,.022,sun,1,72);
   arc([0,1.33,z],.798,0,PI,.011,teal,0,70);
   for(const j of [-1,1])for(let n=0;n<3;n++){
     petal([0,2.064,z],j*(.37+n*.38),.286-n*.047,.047,z*.32,metal,1);
   }
   oval([0,2.084,z*1.12],[.138,.201,.085],sun,1,24);
   oval([0,2.09,z*1.34],[.091,.149,.077],(u,t)=>ramp(0x046385,0x14d9b3,0xaaffee,t),3,28);
  }
  for(let k=0;k<7;k++)drop([0,1.64+k*.037,0],.024,k%2?gold:sun,1,10);
  for(let i=0;i<2;i++)arc([0,1.456,0],.191,i*PI,(i+1)*PI,.016,sun);
  oval([0,1.46,0],[.125,.167,.117],(u,t)=>ramp(0x00a7ff,0x49ffe0,0xeaffda,t),3,32);
  drop([0,1.211,0],.049,cream,2);
  star([-.59,.117,.318],.206,1.6);
 }

 function fan(){
   base(.61);const roses=[0xff5078,0xfa4059,0xf65e6c,0xff6874];
   // Alternate the buds around a tapered, curving branch, with a smaller
   // network growing in front of the main fan.
   function arm(p,a,h,r,d,tone){
     const dx=sin(a)*h,dy=cos(a)*h,dz=(rand()-.45)*.44*h,bend=h*(rand()-.5)*.48;
     const path=t=>add(p,[dx*t+bend*sin(PI*t),dy*t,dz*t+.034*sin(PI*t)]);
     const q=path(1),top=d?sample(roses):0xffc07e;
     tube(path,t=>r*(1-.34*t+.06*cos(10*t)),(u,t)=>blend(tone,top,t+.035*sin(T*u*5)),0,d?12:8,d?10:6);
     oval(q,[r*.8,r*.92,r*.84],top,0,d?12:9);
     if(d){
       for(let j=0;j<4;j++){
         const s=(j+1)*.18,v=path(s),u=T*j*.38;
         drop(add(v,[cos(u)*r*.74,0,sin(u)*r*.74]),min(r*.38,.019),j%2?0xffbb82:0xe94368,0,7)
       }
       arm(q,a*.83-.22-rand()*.36,h*(.77+rand()*.2),r*.737,d-1,top);
       arm(q,a*.72+.21+rand()*.49,h*(.74+rand()*.22),r*.72,d-1,top)
     }else{
       for(let j=0;j<5;j++){
         const v=T*j/5;
         oval(add(q,[r*.72*cos(v),r*.62,r*.72*sin(v)]),[r*.42,r*.75,r*.44],j%2?0xff9963:0xffe290,0,7,-.5*cos(v))
       }
       drop(add(q,[0,r*1.23,0]),r*.53,0xffefd0,3,8)
     }
   }
   for(const s of [-1,0,1])arm([s*.146,.122,0],s*1.03,s?.306:.485,s?.078:.105,4,0xb51c59);
   arm([-.113,.08,.197],-.72,.24,.063,3,0xe94445);
   arm([.122,.07,.2],.68,.22,.061,3,0xd9337d);
 }
 function pearl(){
   base(.82);
   // Both valves grow out from the same hinge. Radial and concentric
   // corrugations continue over the thick scalloped lip onto the reverse.
   for(const rear of [true,false]){
     const pos=(u,t,k)=>{
       const v=(u-.5)*2.52,flute=cos(T*u*13),ridge=.5+.5*flute;
       const s=t*(1-.044*ridge),dent=.071*flute*t+.006*sin(t*130)*t;
       const x=1.056*s*sin(v),f=s*cos(v);
       return rear?[x,.216+1.314*f+.27*s*abs(sin(v)),-.365-.19*f+.4*s*(v/1.3)**2+dent+k*.052]:
         [x,.196+.227*s*s+.071*pow(s,6)+dent*.58+k*.055,-.294+f*1.07+.31*s*abs(sin(v))];
     };
     for(const sign of [-1,1]){
       grid(182,28,(u,t)=>pos(u,t,sign),(u,t)=>{
         const q=sin(T*13*u)*.05+.03*sin(t*135)+.25*cos(T*u*13);
         return sign===-1?ramp(0x361776,0x7541ca,0xc17bff,.19+.56*t+q):
           ramp(0x522079,0xc665d8,0xffc891,min(1,.125+.73*t+q*.47));
       },2)
     }
     grid(182,5,(u,v)=>pos(u,1,2*v-1),metal,1);
     tube(t=>pos(t,1,1),.021,0xffd382,1,8,192);
     for(let i=0;i<=13;i++){
       const u=i/13;
       tube(t=>pos(u,.085+t*.912,1.1),t=>.007+.006*t,0xffdceb,2,7,18);
       drop(pos(u,1,1.05),.043,cream,2,12);
     }
     for(let i=0;i<13;i++)drop(pos((i+.5)/13,1,1.08),.02,0xffd35a,1,8)
   }
   oval([0,.385,.21],[.542,.132,.435],0xaa4d99,2,32);
   loop(a=>[.462*cos(a),.451,.212+.342*sin(a)],.023,gold,1);
   for(let j=0;j<24;j++)drop([.466*cos(j*T/24),.479,.21+.356*sin(j*T/24)],.039,j%2?cream:0xffabd9,2,9);
   oval([0,.837,.174],[.411,.423,.412],(u,t)=>ramp(0x9b65cf,0xfbddea,0xebfdfd,t+.054*cos(T*u*3)),2,80);
   oval([-.133,1.076,.482],[.056,.036,.029],0xffffff,3,18,.45);
   drop([-.041,1.038,.53],.023,0xfdfff6,3,14)
 }
 function coin(p,r,a){
   const f=([x,y,z])=>add(p,rot([x,y,z],a));
   grid(18,5,(u,t)=>{
     const k=[0,.93,1,1,.93,0][Math.round(t*5)]*r;
     return f([k*sin(u*T),r*.18*[-1,-1,-.48,.48,1,1][Math.round(5*t)],k*cos(T*u)])
   },(u,t)=>t>.6?0xffdb63:gold,1,true)
 }
 function chest(){
   const timber=(u,t,p)=>blend(0x672642,0xdf7531,.5+.27*cos(35*p[1]+.51*sin(p[0]*8))+.11*sin(27*p[0]+p[1]*12));
   base(.94,false);
   block([0,.427,0],[.846,.304,.497],.04,0x5b263e);
   for(let i=0;i<4;i++){
     const y=.212+.145*i;
     block([0,y,0],[.854,.069,.505],.015,timber);
     for(let k=0;k<3;k++){
       const a=rand()*.63-.68;
       tube(t=>[a+t*.72,y+.026*(k-1)+.005*cos(t*14+i),.507],t=>.004*sin(t*PI),i%2?0x7b3736:0xf39838,0,5,19)
     }
   }
   block([0,.142,0],[.906,.05,.55],.021,metal,1);
   for(const side of [-1,1]){
     block([0,.718,.514*side],[.906,.05,.039],.021,metal,1);
     block([.864*side,.718,0],[.042,.05,.475],.018,metal,1);
   }
   // A dimmer mound underneath the loose coins closes gaps around the jewels.
   grid(46,30,(u,t)=>{
     const x=(u-.5)*1.65,z=(t-.5)*.96;
     return [x,.741+.213*(1-x*x*1.26)*(.92-2*z*z)+.018*cos(33*z+3*sin(x*21)),z]
   },(u,t)=>blend(0x854122,0xe58d28,.54+.28*sin(34*u)*cos(29*t)),1,false,true);
   const lid=([x,y,z])=>[x,.761+.77*sin(y*1.54),-.48-.255*y-.19*sin(y*PI)+z];
   for(let j=0;j<7;j++)block([0,(j+.5)/7,0],[.85,.069,.066],.018,timber,0,lid);
   // The inside of the lid is lined with quilted velvet.
   grid(52,24,(u,t)=>lid([(u-.5)*1.55,t*.84+.084,.085+.019*abs(sin(u*PI*7)*sin(t*PI*4))]),
     (u,t)=>blend(0x571842,0xae3c55,.67*abs(sin(u*PI*7)*sin(t*PI*4))),0);
   for(let i=1;i<7;i++)for(let j=1;j<4;j++)drop(lid([(i/7-.5)*1.55,j*.21+.084,.092]),.024,gold,1,9);
   for(const k of [0,1])block([0,k,0],[.888,.043,.111],.02,sun,1,lid);
   for(const s of [-1,1]){
     for(let i=0;i<2;i++){
       const x=s*(.793-i*.357);
       block([x,.424,0],[.059,.336,.55],.021,metal,1);
       for(const y of [.254,.581])drop([x,y,.558],.042,cream,1,11);
     }
     for(let i=0;i<9;i++)block([s*.831,(i+.5)/9,0],[.054,.06,.097],.013,metal,1,lid);
     arc([s*.924,.476,.062],.122,PI,2*PI,.026,sun,1,28);
     stone([s*.656,.02,.655],[.203,.067,.163],0x35355f,16);
     for(let n=0;n<4;n++)coin([s*.656,.102+.042*n,.666],.122,.025)
   }
   // Hinged clasp and compass rose
   block([0,.557,.576],[.192,.187,.053],.044,brass,1);
   for(let j=0;j<8;j++)petal([0,.566,.637],j*PI/4,j%2?.182:.214,.069,.018,sun,1);
   oval([0,.565,.674],[.106,.119,.057],jade,3,24);
   drop([0,.585,.723],.034,blue,0,10);
   line([0,.58,.724],[0,.512,.729],.017,blue);
   for(let i=0;i<152;i++){
    const x=rand()*1.47-.74,z=rand()*.866-.39,y=.749+rand()*.024+.222*(1-x*x*1.26)*(.92-2*z*z);
    coin([x,y,z],.074+rand()*.05,(rand()-.5)*.95)
   }
   for(let i=0;i<9;i++){
     const x=(i-4)*.157;
     jewel([x,.895-x*x*.14,.21*cos(i*2.3)],.075+rand()*.058,.173+.16*rand(),.068*sin(i*4),[0x18fada,0xfb42ac,0x9163ff][i%3])
   }
   for(let i=0;i<25;i++){
     const t=i/24;
     drop([.226+.39*t,.995-.84*t*t,.14+1.22*t-.651*t*t],.037,0xffecdd,2,12)
   }
 }
 function jewel(p,r,h,lean,c){
   const hues=[blend(c,0x341677,.66),blend(c,0x5534b4,.36),c,blend(c,0xc1fbff,.46),0xe0ffff];
   const levels=[[0,.62],[.106,.91],[.68,1],[.744,.945],[.92,.418],[1,.022]];
   for(let j=0;j<8;j++){
     const angle=T*j/8;
     function node(j,t){
       const [y,k]=levels[t],a=angle+T*j/8;
       return add(p,[r*k*cos(a)+y*lean,h*y,r*k*sin(a)])
     }
     for(let k=0;k<5;k++){
       const col=[hues[0],hues[1],hues[2],hues[2],hues[3]][k];
       grid(3,4,(u,t)=>{
         const s=t*4+k*4,idx=Math.min(4,Math.floor(s/4)),v=s/4-idx;
         const pt=b=>add(mul(node(b,idx),1-v),mul(node(b,idx+1),v));
         return add(mul(pt(0),1-u),mul(pt(1),u));
       },(u,t)=>blend(col,hues[j%3+2],.19+.65*t+.07*u),4,false,true)
     }
     if(j%2===0)line(node(0,1),node(0,2),r*.025,blend(c,0xeaffff,.72),3,6)
   }
 }
 function facets(){
   base(.764);
   for(const s of [-1,1]){
     jewel([s*.357,.064,-.183],.224,s===1?1.52:1.25,s*.322,s===1?0x8059ff:0x30afef);
     jewel([s*.462,.08,.015],.155,.828,s*.394,0x56f9e2)
   }
   jewel([-.183,.07,-.065],.294,1.933,.234,0x846dff);
   jewel([.1,.064,.252],.197,1.181,.184,0xcf6fff);
   jewel([-.377,.057,.243],.169,.944,-.119,0x688cff);
   for(let j=-3;j<=3;j++)jewel([j*.172,.074,.42],.082+rand()*.032,.223+rand()*.336,j*.039,j%2?0x5ce5df:0x897fff);
   for(let j=0;j<3;j++){
     const arc=a=>[.48*cos(a),.56+j*.22+.154*cos(a+.51)+.176*sin(a),.403*sin(a)];
     tube(t=>arc(T*t),.012,metal,1,7,74);
     for(let i=0;i<12;i++)drop(arc(T*i/12),.028,i%3===0?0x95ffff:sun,i%3===0?3:1,9)
   }
   for(let k=0;k<4;k++)petal([.11,1.365,.239],PI*.5*k,k%2?.091:.16,.026,0,0xe5fff9,3)
 }
 function leaves(){
   base(.655,false);
   for(let j=0;j<25;j++){
     const a=j*2.4,z=.68*sin(a),x=.78*cos(a),h=(1.37+.91*rand())*(1-.26*abs(x)-.23*z),s=.15*rand()+.078;
     const form=(u,t)=>{
       const k=pow(sin(PI*t),.71),l=cos(u*T),f=sin(u*T),phi=a*.48+t*2.27;
       const edge=k*(.036*sin(14*t+a)+s);
       return [x*(.16+.91*t)+.162*t*sin(t*7+a)+edge*l*cos(phi),
          h*t+.035*l*k*cos(16*t),z*t*.81+.061*t*cos(t*8+a)+edge*l*sin(phi)+s*k*.16*f]
     };
     grid(18,43,form,(u,t)=>ramp(0x082450,j%2?0x12b698:0x229aaf,j%3?0x65ffbe:0xecff81,min(1,t+.13*cos(T*u*2))),5,true);
     tube(t=>form(.25,t),t=>.012*sin(PI*t)**.6,(u,t)=>blend(teal,0xc6ee5b,t),5,6,32);
     if(j%3===0)for(let k=0;k<3;k++)drop(form(0,.78+k*.06),.024-.004*k,0xc3ffff,3,8)
   }
   for(const s of [-1,1]){
     const path=t=>[s*(.51*t+.123*sin(t*6)),.14+t*(s<0?1.13:.8),.363+.05*sin(7*t)];
     tube(path,.019,0x68deac,5);
     for(let j=0;j<9;j++)petal(path(1),j*T/9,j%2?.165:.116,.042,.072, j%2?0xffb462:0xff717b,2);
     drop(add(path(1),[0,0,.046]),.067,cream,3)
   }
 }
 function jelly(){
  const cap=(a,t)=>{
    const r=sin(1.745*t)*(.964+.046*cos(a*12)*t+.014*cos(a*24)*t);
    return [r*cos(a),.854*cos(1.72*t)-.045*t+.066*cos(a*12)*t**7,r*sin(a)];
  };
  grid(144,55,(u,t)=>cap(T*u,t),(u,t)=>ramp(0xffd6ff,0xba6dff,0x6331ce,t-.093*sin(12*T*u)*t),6,true);
  for(let i=0;i<12;i++){
    const a=T*i/12;
    tube(t=>cap(a,.024+.973*t),t=>.003+.009*t,0xf3bfff,3,7,32);
    for(let j=0;j<4;j++)drop(cap(a+.1+.08*j,.55+.084*cos(j*4+i)),j===2?.022:.013,0xffe4ff,3,7);
    const q=a+PI/12;
    const path=t=>{
      const r=.807-.34*t+.094*sin(t*11+i*.38);
      return [r*cos(q+t*.44)+.26*t*t,-.09-(1.32+.9*(.5+.5*sin(i*4.8)))*t,r*sin(q+t*.44)]
    };
    tube(path,t=>.013*(1-.75*t),i%2?0xd9b5ff:0xffa2fa,3,7,41);
    drop(path(1),.019,0xe984ff,3,8);
    drop(cap(q,.917),.04,0xffebff,3,11)
  }
  for(const v of [.87,1])loop(a=>cap(a,v),v===1?.023:.009,0xffcdff,3,144,8);
  for(let i=0;i<5;i++){
   const a=i*T/5,h=1.73+.39*cos(10*i);
   const p=(t,s)=>{
    const f=a+2.44*t+.49*sin(t*9+i*.58),r=.194+.118*t+.09*sin(t*12-i)+s*(.118+.045*cos(t*49))*(1-t**4);
    return [cos(f)*r+.27*t*t,-.045-t*h,sin(f)*r]
   };
   grid(9,67,(u,t)=>p(t,2*u-1),(u,t)=>ramp(0x7736f0,0xd695fd,0xffbbea,t+.23*sin(6*u)),2);
   for(const s of [-1,1])tube(t=>p(t,s),t=>.014-.01*t,0xfdaaff,3,6,54)
  }
  oval([0,.01,0],[.422,.155,.405],0xc67af1,6,30)
 }
 function cliff(){
   for(let i=0;i<6;i++){
     const x=(i-2.5)*.284,z=rand()*.54-.31,r=.23+rand()*.159,h=.36+.32*rand()+.65*(1-abs(x)),phase=rand()*T;
     grid(42,25,(u,t)=>{
       const a=u*T,k=r*(1-.32*t)*(.94+.053*sin(5*a+t*4+phase)+.06*cos(8*a+t*2)+.046*cos(T*t*4))*
       (1-.25*t**7)*min(1,(1-t)*25);
       return [x+.08*t+k*cos(a),h*t+.25*k*t*sin(a+phase),z+k*sin(a)]
     },(u,t)=>ramp(0x100f39,0x2d3274,i%2?0x4fb3c0:0x7462b8,.08+.82*t**3+.051*sin(17*t)),0,true,true)
   }
   for(let k=0;k<8;k++)stone([rand()*1.3-.65,.12,.26],[.286,.16+rand()*.34,.196],k%2?0x353768:0x2e4471,16)
 }
 function lantern(){
   for(let j=0;j<7;j++){
     const h=.4+rand()*.97,x=(j-3)*.204,a=j*1.32;
     const path=t=>[x+.063*sin(a+8*t),1.44-h*t,.12*sin(a+t*4)];
     tube(path,t=>.013+.016*(1-t),0x17677e,5,7,28);
     for(let i=0;i<5;i++){
       const t=.18+.121*i;
       petal(path(t),(i%2?-1:1)*(2.47+rand()*.55),.129,.027,.067,i%2?0x127988:0x105069,5)
     }
     const p=path(1);
     oval(p,[.058,.113,.06],(u,t)=>ramp(0x70fadb,0x21bdcd,0x094964,t),3,16);
     oval(add(p,[0,.085,0]),[.064,.048,.06],0x277e7d,0,10);
     line(add(p,[0,-.102,0]),add(p,[0,-.153,0]),.006,0x51caca,3,7);
     drop(add(p,[0,-.153,0]),.022,0xacfff5,3,8)
   }
 }
 function garden(){
   for(let k=-1;k<=1;k++){
     const arm=t=>[k*.24+t*.37*k+.123*sin(5*t+k),t*(1.16-.43*abs(k)),.13*sin(4*t)];
     tube(arm,t=>.02*(1-t)+.009,0xd34998,5,8,18);
     for(let i=1;i<13;i++){
       const u=i/13;
       for(let s of [-1,1]){
        const v=(1-u)*.24+.05;
        petal(arm(u),s*(.66+.28*sin(i*7))-.37*k,v,.025+v*.029,s*.082,(a,t)=>ramp(0x41256b,0xc43696,0xff96bd,t),5)
       }
     }
     drop(arm(1),.033,0xffabaa,3,9)
   }
   tuft([-.2,0,.188],.41);tuft([.273,0,.29],.273);
 }
 function sand(){
  grid(230,106,(u,t)=>{
    const x=(u-.5)*4.74,z=(t-.5)*1.13;
    return [x,.017*sin(x*7+z*18)+.006*sin(23*x+4*z)*sin(46*z)+.007*sin(54*z+sin(6*x)*4),z];
  },(u,t,[x,y,z])=>ramp(0x1c2758,0x645590,0x89acbc,.48+y*5+.094*cos(x*9+z*18)+.11*sin(z*34+cos(x*4))),7,false,true);
  for(let i=0;i<186;i++){
   const x=4.44*rand()-2.22,z=rand()-.5,k=.006+.027*rand()**3;
   stone([x,.019,z],[k*1.36,k*.63,k],sample([0x366e83,0x907299,0x4ab1ba,0x794985,0xe58a91]),8)
  }
  for(let k=0;k<115;k++)drop([4.27*rand()-2.12,.024,rand()-.5],.0016+rand()*.003,0xffeeb7,2,6)
 }
 const builders=[arch,fan,pearl,chest,facets,leaves,jelly,cliff,()=>star([0,0,0],1),lantern,garden,sand];
 builders[index]();
 return {a:new Float32Array(verts),b:new Uint32Array(indices)}
}
return {names,build}
})();
