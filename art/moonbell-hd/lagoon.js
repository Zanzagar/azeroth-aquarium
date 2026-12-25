// Separate depth buffer for the reef. The fish pass and saved layout remain independent.
const lagoon=(()=>{
 const surface=document.createElement('canvas');
 const g=gl&&surface.getContext('webgl2',{alpha:true,antialias:true,preserveDrawingBuffer:true});
 let shader,failed=false;
 const ready=()=>!!g&&!failed&&!g.isContextLost();
 const active=()=>swim&&!flat&&hasPaint&&matchScene&&artMode==='hd'&&ready();
 const centers=[1.13,.901,.71,.722,1.01,1.1,-.73,.58,.13,.78,.53,0];
 const fields=[2.96,2.96,2.76,2.62,2.99,2.98,4.12,2.84,2.62,2.07,1.92,5.17];
 const store=new Map(),still=new Map();
 const vert=`#version 300 es
 precision highp float;
 layout(location=0) in vec3 point;
 layout(location=1) in vec3 normal;
 layout(location=2) in vec3 color;
 layout(location=3) in float kind;
 uniform vec2 view;
 uniform vec3 frame;
 uniform float phase;
 uniform highp int item;
 out vec3 pos, nrm, albedo;
 flat out highp int mat;
 vec3 pose(vec3 p){
   float c=cos(view.x),s=sin(view.x),u=cos(view.y),v=sin(view.y);
   float z=c*p.z-s*p.x;
   return vec3(c*p.x+s*p.z,u*p.y-v*z,u*z+v*p.y);
 }
 void main(){
   vec3 p=point;
   if(item==6){
    float t=phase,trail=max(-p.y,0.);
    float contract=(.5-.5*cos(t-.27*p.y))*smoothstep(-.9,.04,p.y);
    p.xz*=1.-.17*contract;
    p.y+=.106*contract*(p.y+.5);
    p.x+=trail*(.146*sin(1.58*trail-t*.8+point.z)+.07*cos(3.5*trail-t));
    p.z+=.078*trail*cos(trail*2.-t*.96+point.x);
   }
   if(item==5||item==9||item==10)p.x+=phase*.042*point.y*point.y*sin(point.z*4.+point.y*2.1);
   pos=p;
   vec3 world=pose(p-vec3(0.,frame.x,0.));
   gl_Position=vec4(world.xy*frame.yz,-world.z*.24,1.);
   nrm=pose(normal);albedo=color;mat=int(kind+.1);
 }`;
 const frag=`#version 300 es
 precision highp float;
 in vec3 pos, nrm, albedo;
 flat in highp int mat;
 uniform float night;
 uniform highp int item;
 out vec4 pixel;
 void main(){
   vec3 n=normalize(nrm);
   if(n.z<0.)n=-n;
   float up=.5+.5*n.y;
   float edge=pow(1.-max(.0,n.z),2.5);
   vec3 light=normalize(vec3(-.56,.9,.56));
   float key=max(dot(n,light),0.);
   float fill=max(dot(n,normalize(vec3(.77,.47,-.55))),0.);
   float spec=pow(max(.0,dot(n,normalize(vec3(-.35,.52,1.)))),mat==1?32.:21.);
   float sweep=pow(max(.0,dot(n,normalize(vec3(.7,.19,.5)))),16.);
   float haze=smoothstep(.02,.55,pos.y);
   float ao=(item<6||item==7||item==10)?(.65+.35*haze):1.;
   vec3 rgb=albedo*(vec3(.44,.46,.57)+.105*up+key*vec3(.69,.68,.66));
   rgb+=vec3(.24,.57,.67)*fill*.5+edge*vec3(.09,.19,.25);
   rgb+=spec*vec3(.24,.26,.27);
   float alpha=1.,lit=.0;
   if(mat==1){
     rgb+=vec3(.81,.68,.41)*spec+.25*sweep+.14*edge;
     rgb*=.92+.13*sin(6.*n.y+.5*n.x);
   }else if(mat==2){
     rgb+=vec3(.37,.28,.34)*spec+vec3(.09,.07,.14)*sin(n.y*7.+n.x*2.)+.24*sweep;
     rgb=mix(rgb,vec3(.6,1.,1.),edge*.38);lit=.1;
   }else if(mat==3){
     rgb=albedo*(.92+.33*key)+spec*.69+.21*edge;lit=.66;
   }else if(mat==4){
     rgb+=vec3(.05,.19,.29)*edge+.18*fill+.17*sin(12.*pos.y+n.x*7.)*albedo;
     rgb+=.25*sweep;lit=.19;
   }else if(mat==5){
     rgb+=albedo*.29*max(0.,dot(-n,light));lit=.08;
   }else if(mat==6){
     rgb+=vec3(.34,.04,.51)*edge+.41*spec;lit=.43;
     alpha=.68+.29*edge;
   }else if(mat==7){
     float a=abs(sin(38.*pos.z+2.3*sin(4.*pos.x+pos.z*3.)+cos(8.*pos.x+pos.z*8.)));
     rgb=albedo*(.59+up*.36)+.115*pow(1.-a,3.);
   }
   if(item==6)lit+=.18;
   rgb*=ao;
   vec3 dusk=rgb*vec3(.39,.51,.78)+edge*vec3(.06,.17,.33)+albedo*lit;
   pixel=vec4(mix(rgb,dusk,night),alpha);
 }`;
 function start(){
  shader=g.createProgram();
  for(const [kind,source] of [[g.VERTEX_SHADER,vert],[g.FRAGMENT_SHADER,frag]]){
   const stage=g.createShader(kind);g.shaderSource(stage,source);g.compileShader(stage);
   if(!g.getShaderParameter(stage,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(stage));
   g.attachShader(shader,stage)
  }
  g.linkProgram(shader);
  if(!g.getProgramParameter(shader,g.LINK_STATUS))throw Error(g.getProgramInfoLog(shader));
  g.useProgram(shader);g.enable(g.DEPTH_TEST);
  g.blendFuncSeparate(g.SRC_ALPHA,g.ONE_MINUS_SRC_ALPHA,g.ONE,g.ONE_MINUS_SRC_ALPHA);
 }
 function mesh(i){
   if(store.has(i))return store.get(i);
   const {a,b}=reefs.build(i),vao=g.createVertexArray();
   g.bindVertexArray(vao);
   g.bindBuffer(g.ARRAY_BUFFER,g.createBuffer());
   g.bufferData(g.ARRAY_BUFFER,a,g.STATIC_DRAW);
   for(let k=0;k<4;k++){g.vertexAttribPointer(k,k===3?1:3,g.FLOAT,false,40,k*12);g.enableVertexAttribArray(k)}
   let opaque=b.length;
   if(i===6){
     const counts=[[],[]];
     for(let k=0;k<b.length;k+=3)counts[Number(a[b[k]*10+9]===6)].push(b[k],b[k+1],b[k+2]);
     opaque=counts[0].length;b.set(counts[0]);b.set(counts[1],opaque)
   }
   g.bindBuffer(g.ELEMENT_ARRAY_BUFFER,g.createBuffer());g.bufferData(g.ELEMENT_ARRAY_BUFFER,b,g.STATIC_DRAW);
   const data={vao,opaque,count:b.length};
   store.set(i,data);return data
 }
 function render(i,yaw,tilt,night,width=512,height=width,phase=0,span=fields[i],cy=centers[i]){
   if(surface.width!==width||surface.height!==height){surface.width=width;surface.height=height}
   if(!shader)start();
   const {vao,count,opaque}=mesh(i);
   const loc=s=>g.getUniformLocation(shader,s);
   g.viewport(0,0,width,height);g.clear(g.COLOR_BUFFER_BIT|g.DEPTH_BUFFER_BIT);
   g.uniform3f(loc('frame'),cy,2/span,2*width/(height*span));
   g.uniform2f(loc('view'),yaw,tilt);g.uniform1f(loc('night'),Number(night));
   g.uniform1f(loc('phase'),phase);g.uniform1i(loc('item'),i);
   g.bindVertexArray(vao);
   g.drawElements(g.TRIANGLES,opaque,g.UNSIGNED_INT,0);
   if(opaque<count){
     g.enable(g.BLEND);g.depthMask(false);
     g.drawElements(g.TRIANGLES,count-opaque,g.UNSIGNED_INT,opaque*4);
     g.depthMask(true);g.disable(g.BLEND)
   }
   return surface
 }
 function frame(i,yaw,night,tilt=.248,span=3.18,cy=1,size=456){
   const key=[yaw,night,tilt,span,cy,size].join('/');
   const name=i<6?i:i+'/'+yaw;
   if(still.get(name)?.key===key)return still.get(name).picture;
   const picture=document.createElement('canvas');picture.width=picture.height=size;
   picture.getContext('2d').drawImage(render(i,yaw,tilt,night,size,size,0,span,cy),0,0);
   still.set(name,{key,picture});return picture
 }
 function backdrop(c,w,h,night,rand){
   const {sin,cos,PI}=Math;
   const radius=Math.min(w/1.62,h), d=radius/585;
   const shade=(y,k,arr)=>{
     const gradient=c.createLinearGradient(0,y,0,k);
     arr.forEach((a,i)=>gradient.addColorStop(i/(arr.length-1),a));
     c.fillStyle=gradient;c.fillRect(0,y,w,k-y)
   };
   shade(0,h,night?['#071b49','#142869','#241754','#100e32']:['#085f76','#126688','#214d86','#31215c','#110e37']);
   c.save();c.translate(w*.495,0);c.scale(w/1040,h/595);
   radiance(c,0,-26,635,night?'#594ae0d0':'#23dfe6da');
   radiance(c,0,-65,333,night?'#74c7ff9f':'#c0fffedf');c.restore();
   for(let j=0;j<313;j++){
    const x=rand()*w,y=.109*h*rand()**3;
    c.fillStyle=night?'#91dbff1d':'#cefdf823';c.beginPath();
    c.ellipse(x,y,d*(5+rand()*44),d*(.4+rand()*1.2),.01,0,PI*2);c.fill()
   }
   const place=(i,x,y,sz,yaw,alpha=1,theta=.15)=>{
     const img=frame(i,yaw,night,theta,3.42,.67,i===7?784:400);
     c.globalAlpha=alpha;c.drawImage(img,x-1.71*sz,y-(1.71+.67*cos(theta))*sz,sz*3.42,sz*3.42);c.globalAlpha=1;
   };
   // Stone tiers and pendant gardens. Their spacing depends on the glass width.
   for(let k=0;k<3;k++)for(let j=-1;j<=14;j++){
     const u=(j+rand()*.49)/13,edge=Math.min(1,Math.abs(2*u-1))**4;
     place(7,u*w,h*(.817+.014*k),h*(.12+rand()*.144+edge*.55)*(1-k*.133),((j+k)%4)*.75,[.18,.36,.87][k])
   }
   for(let s of [-1,1]){
    c.save();c.translate(s===1?0:w,0);c.scale(s,1);
    const shelf=u=>h*(.185*Math.max(0,1-u*2.68)**1.65+.006*Math.cos(71*u+s));
    for(let j=0;j<9;j++){
      const u=(j+.25)*.039;
      const sz=h*(.043+(1-u*2.63)**2*(.153+.152*rand()));
      const y=shelf(u)+sz*1.09;
      place(9,w*u,y,sz,[.3,-.14,1.2,.77][j%4],.8,.1);
      if(j%2===0)radiance(c,w*u,y-.19*sz,.21*sz,'#61f1d73f')
    }
    c.save();c.scale(1,-1);
    for(let j=0;j<10;j++){
      const u=j*.04;
      place(7,w*u,.062*h,h*(.056+.123*(1-u*2.65)**2),j%2?.75:0,.91);
    }
    c.restore();
    const crag=c.createLinearGradient(0,0,0,h*.21);
    crag.addColorStop(0,'#061126');crag.addColorStop(.8,'#0d2241');crag.addColorStop(1,'#163756');
    c.fillStyle=crag;c.beginPath();c.moveTo(0,0);
    for(let j=0;j<=92;j++){
      const u=j/250;
      c.lineTo(w*u,shelf(u)+h*.012*Math.sin(j*.544+s)*Math.max(0,1-u*2.4))
    }
    c.lineTo(w*.38,0);c.closePath();c.fill();c.restore();
   }
   const stamps=Math.ceil(w/radius*10);
   for(let j=0;j<=stamps;j++){
     const u=(j+rand()*.5)/stamps,e=Math.abs(u*2-1)**5;
     place(10,w*u,h*(.83+.02*rand()),radius*(.065+.067*rand()+.2*e),(j%3-1)*.46,.54)
   }
   const floor=render(11,0,.398,night,1600,240,0,4.28,0);
   c.drawImage(floor,0,h*.78,w,h*.326);
   // Bury the lower lip of the rocks and let the sand merge into the distance.
   const wash=c.createLinearGradient(0,h*.793,0,h*.958);
   wash.addColorStop(0,'#15174400');wash.addColorStop(.34,night?'#0c1430af':'#26214b94');wash.addColorStop(1,'#15163200');
   c.fillStyle=wash;c.fillRect(0,h*.79,w,h*.18);
   for(const [u,v,q] of [[.069,.924,.027],[.353,.933,.019],[.801,.941,.031],[.62,.868,.016],[.191,.965,.011]]){
     place(8,w*u,h*v,radius*q,0,.85,.58)
   }
   for(let j=0;j<10;j++){
     const u=rand();
     if(u>.17&&u<.88)continue;
     place(10,w*u,h*(.883+rand()*.046),radius*(.05+rand()*.045),j%2?.46:0,.87)
   }
   const grad=c.createRadialGradient(w/2,h*.5,h*.27,w/2,h*.5,Math.hypot(w,h)*.55);
   grad.addColorStop(0,'#01163100');grad.addColorStop(.64,'#05152f12');grad.addColorStop(1,'#04071daf');
   c.fillStyle=grad;c.fillRect(0,0,w,h)
 }
 let jellyFrame;
 function jellies(c,w,h,t,night){
  // Reuse the same three poses while the player edits a paused design.
  const key=[t,w,h,night].join('/');
  if(jellyFrame?.key===key){c.drawImage(jellyFrame.canvas,0,0,w,h);return}
  const canvas=jellyFrame?.canvas||document.createElement('canvas');
  if(canvas.width!==c.canvas.width||canvas.height!==c.canvas.height){
   canvas.width=c.canvas.width;canvas.height=c.canvas.height
  }
  const layer=canvas.getContext('2d');
  layer.setTransform(canvas.width/w,0,0,canvas.height/h,0,0);layer.clearRect(0,0,w,h);
  paintJellies(layer,w,h,t,night);
  jellyFrame={key,canvas};c.drawImage(canvas,0,0,w,h)
 }
 function paintJellies(c,w,h,t,night){
  const d=Math.min(h,w)/610;
  for(const [u,v,sz,p,alpha] of [[.415,.312,17,2,.47],[.633,.479,24,.73,.52],[.54,.326,54,4.8,.94]]){
    const scale=sz*d,b=t*1.46+p;
    c.save();c.translate(w*u+scale*.34*Math.sin(b*.24),h*v+scale*(.25*Math.sin(b*.59)+.11*Math.cos(b-.45)));
    c.rotate(-.1+.17*Math.sin(p+t*.52));c.globalAlpha=alpha;
    radiance(c,0,0,scale*1.97,sz>40?'#e680ff7c':'#76f5ff82');
    if(sz<40)c.filter='hue-rotate(-59deg) saturate(1.24)';
    const art=render(6,.37*Math.cos(t*.38+p),.16,night,320,320,b,4.34,-.73);
    c.drawImage(art,-2.17*scale,-1.45*scale,4.34*scale,4.34*scale);c.restore()
  }
 }
 function piece(c,i,angle,night){
    const theta=.244;
    const img=frame(i,angle*Math.PI/180,night,theta);
    c.drawImage(img,-1.59,-1.59-Math.cos(theta),3.18,3.18)
 }
 if(g){
  surface.addEventListener('webglcontextlost',e=>{e.preventDefault();still.clear();store.clear();shader=null;panorama=null;repaint()});
  surface.addEventListener('webglcontextrestored',()=>{failed=false;panorama=null;repaint()});
 }
 return {active,ready,render,frame,mesh,backdrop,jellies,piece,fields,centers,
   stop(){failed=true;panorama=null;still.clear()}};
})();
