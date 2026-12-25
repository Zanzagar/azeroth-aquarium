// Painted layers for the cove. Static stonework, sea fans and rippled sand
// are redrawn only for a change of viewport or lighting.
let panorama;
function shore(w,h,r,night){
 const key=[w,h,r,night,habitat,lagoon.active()].join('/');
 if(panorama?.key===key)return panorama.image;
 const image=document.createElement('canvas');image.width=Math.floor(w*r);image.height=Math.floor(h*r);
 const c=image.getContext('2d');c.scale(r,r);
 let salt=293;
 const random=()=>((salt=Math.imul(salt,1664525)+1013904223>>>0)/4294967296);
 const {sin,cos,PI}=Math;
 const gradient=(y1,y2,...cols)=>{
   const g=c.createLinearGradient(0,y1,0,y2);
   cols.forEach((col,i)=>g.addColorStop(i/(cols.length-1),col));return g;
 };
 const fill=(color,fn)=>{c.beginPath();fn();c.closePath();c.fillStyle=color;c.fill()};
 const disk=(x,y,a,b,color)=>fill(color,()=>c.ellipse(x,y,a,b,0,0,PI*2));
 const unit=Math.min(h,w)/590;
 if(habitat===1&&lagoon.active()){
   lagoon.backdrop(c,w,h,night,random);panorama={key,image};return image;
 }
 if(habitat===1)grotto(c,w,h,night,random);
 else{
 c.fillStyle=gradient(0,h,...(night?['#114168','#0c2754','#101338','#160f30']:['#289dab','#126288','#11375d','#14253f']));
 c.fillRect(0,0,w,h);
 const beam=c.createRadialGradient(w*.45,-h*.1,0,w*.45,-h*.1,h*.98);
 beam.addColorStop(0,night?'#6aaedeaa':'#d6ffeae0');
 beam.addColorStop(1,'#051a3300');
 c.fillStyle=beam;c.fillRect(0,0,w,h);
 // Broken surface reflections.
 for(let i=0;i<425;i++){
   const x=w*random(),y=h*.124*random()**2;
   disk(x,y,unit*(4+random()*41),unit*(.6+random()*2.3),night?'#73c4ff10':'#ddfff51b');
 }
 function ridge(level,color,phase){
   fill(color,()=>{
     c.moveTo(0,h);
     for(let k=0;k<=170;k++){
       const f=k/170;
       const y=level-.043*sin(f*15+phase)-.022*cos(f*39+phase*2)-.2*(Math.abs(2*f-1)**2)-random()*.014;
       c.lineTo(f*w,h*y);
     }
     c.lineTo(w,h);
   });
 }
 ridge(.72,night?'#11163855':'#0a325b4d',0);
 // Ruined arcade on the far shelf.
 c.save();c.translate(w*.65,h*.78);c.scale(unit,unit);
 c.fillStyle=night?'#09133384':'#0f315b8c';
 for(let i=-2;i<=2;i++){
   const x=i*89,y=[-104,-157,-191,-144,-170][i+2];
   c.fillRect(x,y,16,-y);c.fillRect(x-4,y,24,10);c.fillRect(x-6,y+14,28,3);
   if(i===-1||i===0){
     c.beginPath();c.arc(x+52,-133,54,PI,2*PI);c.arc(x+52,-133,37,2*PI,PI,true);c.fill();
   }
 }
 c.restore();
 ridge(.788,night?'#0b1239bb':'#092953a6',2);
 // Two receding bands of branching fans and ribbon grasses.
 for(let layer=0;layer<2;layer++){
   for(let j=0;j<67;j++){
     const x=random(),side=Math.abs(2*x-1)**2;
     const y=(.85+layer*.025-.116*side)*h;
     const size=unit*(.1+.57*random()+side*.89)*(layer?.91:1);
     c.save();c.translate(w*x,y);c.scale(size,size);
     const col=night?(layer?'#101030':'#0b1e42'):(layer?'#082b46':'#0c435e');
     if(j%4){
       for(let n=0;n<8;n++){
         const dx=(random()-.5)*128,dy=-38-random()*139;
         fill(col,()=>{c.moveTo(0,4);c.bezierCurveTo(0,dy*.42,dx-22,dy*.61,dx,dy);c.bezierCurveTo(dx-4,dy*.73,21,dy*.29,0,4)});
       }
     }else{
       const fork=(x,y,a,n)=>{
         const X=x+sin(a)*n*6,Y=y-cos(a)*n*7;
         c.lineCap='round';c.lineWidth=n*2.6;c.strokeStyle=col;c.beginPath();c.moveTo(x,y);c.lineTo(X,Y);c.stroke();
         if(n>1){fork(X,Y,a*.7+.23+random()*.55,n-1);fork(X,Y,a*.7-.25-random()*.55,n-1)}
       };
       fork(0,0,0,5);
     }
     c.restore();
   }
 }
 }
 const floor=gradient(h*.77,h,...(habitat===1?(night?['#0d0e32','#211452','#431874','#0c1032']:['#25184c','#51438f','#8176ac','#112a59']):night?['#102049','#353671','#15234c','#08152a']:['#0e4c66','#448792','#70aeaa','#224d61']));
 fill(floor,()=>{
   c.moveTo(0,h);for(let i=0;i<=90;i++)c.lineTo(i*w/90,h*(.825+.012*sin(i*.34)-.05*(i/45-1)**2));
   c.lineTo(w,h)
 });
 for(let j=0;j<43;j++){
   const x=w*random(),y=h*(.838+.16*random());
   fill(j%2?'#04132a1e':'#acffff23',()=>{
     c.moveTo(x-120*unit,y);
     c.bezierCurveTo(x,y-17*unit,x+28*unit,y+7*unit,x+132*unit,y-3*unit);
     c.bezierCurveTo(x,y+14*unit,x-27*unit,y-13*unit,x-120*unit,y);
   });
 }
 for(let i=0;i<w*.65;i++){
   const x=random()*w, y=(.834+.172*random())*h, size=unit*(.5+random()**3*5);
   if(i%7===0)disk(x,y+1.2*size,2.3*size,.73*size,'#051a3340');
   disk(x,y,(i%7?1:2)*size,(i%7?.32:1.16)*size,i%7===0?'#113856ad':i%2?'#061b3a52':'#d7fff44d');
   if(i%7===0)disk(x-size*.3,y-size*.45,size*1.41,.49*size,'#65b6ba7d');
 }
 const dim=c.createRadialGradient(w*.5,h*.45,.22*h,w*.5,h*.45,Math.hypot(w,h)*.55);
 dim.addColorStop(0,'#020a1400');dim.addColorStop(.62,'#04112112');dim.addColorStop(1,'#020916b9');
 c.fillStyle=dim;c.fillRect(0,0,w,h);
 panorama={key,image};return image;
}
function radiance(c,x,y,r,color){
 const g=c.createRadialGradient(x,y,0,x,y,r);
 g.addColorStop(0,color);g.addColorStop(1,color.slice(0,7)+'00');
 c.fillStyle=g;c.fillRect(x-r,y-r,2*r,2*r)
}
function water(c,w,h,t,r,night){
 const sky=habitat===1&&matchScene&&!flat&&hasPaint&&horizons[artMode];
 if(sky){
   c.drawImage(sky,0,0,w,h);
   if(artMode==='playful'){
     // Rounded sand banks rise behind the front layer of ornaments.
     c.save();
     for(let j=0;j<3;j++){
       const y=h*(.845+j*.058);
       const bank=c.createLinearGradient(0,y-.024*h,0,y+.13*h);
       bank.addColorStop(0,['#9987c9','#d5a2be','#f2c7ab'][j]);
       bank.addColorStop(.2,['#645ba4','#976eb3','#b685bd'][j]);
       bank.addColorStop(1,'#483d8a');
       c.beginPath();c.moveTo(0,h);
       for(let x=0;x<=w+6;x+=6)c.lineTo(x,y+h*(.016*Math.sin(x/w*11+1.4*j)+.008*Math.cos(x/w*19+j)));
       c.lineTo(w,h);c.fillStyle=bank;c.fill();
       for(let i=0;i<95;i++){
         const x=(.5+.5*Math.sin(i*3.8+j))*w;
         c.beginPath();c.ellipse(x,y+(.037+.017*Math.cos(i*13))*h,(1+i%5)*1.05,1.2,0,0,2*Math.PI);
         c.fillStyle=i%3?'#f8e5d753':'#461f6850';c.fill();
       }
     }
     c.restore();
   }
   c.fillStyle=night?'#020c2da8':'#06173024';c.fillRect(0,0,w,h);
 }else{
   c.drawImage(shore(w,h,r,night),0,0,w,h);
 }
 if(habitat===1&&lagoon.active())lagoon.jellies(c,w,h,t,night);
 else if(habitat===1)driftBells(c,w,h,t,night,sky?artMode:'classic');
 c.save();
 const {sin,cos,PI}=Math;
 const unit=Math.min(w,h)/590;
 const beams=c.createLinearGradient(0,0,0,h*.9);
 beams.addColorStop(0,night?'#6ecbff19':'#ffffe01b');
 beams.addColorStop(1,'#b4fff600');
 c.fillStyle=beams;
 for(let i=0;i<16;i++){
   const x=w*(.05+.073*i+.038*sin(i*117+t*.134)),width=(.004+.03*(.5+.5*sin(i*157.87))**3)*w;
   c.globalAlpha=.24;
   for(let j=-2;j<=2;j++){
     const dx=j*w*.002;
     c.beginPath();c.moveTo(x+dx,0);c.lineTo(x+width+dx,0);
     c.lineTo(x+width*2-h*.21+dx*3,h);c.lineTo(x-h*.32+dx*3,h);c.fill()
   }
 }
 for(let i=0;i<180;i++){
   const x=w*(.5+.498*sin(81*i)+.013*cos(9*i+t*.37));
   const y=h*(1-((i*.3382+t*.014)%1));
   const a=(1+sin(13*i+t))*.5;
   c.globalAlpha=.15+.42*a;
   c.fillStyle=night?'#9beaff':'#e3fffe';
   c.beginPath();c.arc(x,y,(.67+i%4*.31)*unit,0,PI*2);c.fill();
   if(i%9===0)radiance(c,x,y,9*unit,'#97ffec9e');
 }
 c.globalAlpha=1;
 for(const [i,p] of layout.entries()){
   if(p.hidden||i===5||i===1)continue;
   const x=w*p.across*.01, y=h*(.96-.00122*p.depth);
   const u=Math.min(h*.121,w*.08)*p.objectSize/100*(1.14-p.depth*.0038);
   const offset=[1.38,0,.8,.88,1.1][i]*u;
   radiance(c,x,y-offset,u*1.29,['#54ffef5d','','#dd93ff7e','#ffc64b4e','#55a6ff8c'][i]);
   for(let j=0;j<6;j++){
     const progress=(j/6+t*.053+i*.38)%1;
     const X=x+unit*(14*sin(progress*21+j)+9*cos(t*.52+i)),Y=y-offset-progress*h*.62;
     const size=unit*(1.35+3.9*progress);
     c.globalAlpha=.66*(1-progress);
     c.beginPath();c.arc(X,Y,size,0,PI*2);
     c.strokeStyle='#cdffffae';c.lineWidth=unit*.82;c.stroke();
     c.beginPath();c.arc(X,Y,size*.67,3.6,4.67);c.lineWidth=unit*1.4;
     c.strokeStyle='#faffff';c.stroke();
   }
   c.globalAlpha=1;
 }
 c.restore();
}
