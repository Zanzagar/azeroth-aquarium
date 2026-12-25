const propNames=['Tide arch','Fan coral','Pearl shell','Lost coffer','Violet crystal','Sea grass'];
const original=[
 [14,72,118,14],[27,24,90,-11],[44,38,79,9],[69,33,94,-18],[87,72,109,3],[95,23,90,-21],
].map(([across,depth,objectSize,angle])=>({across,depth,objectSize,angle,hidden:false}));
let layout=structuredClone(original), editing=false, current=0;
const moves=[];
const cancelMoves=[];
function endMoves(){
 for(const cancel of cancelMoves)cancel();
 for(const name of fields)delete id(name).dataset.drag;
}
const fields=['across','depth','objectSize','angle'];
const bounds={across:[5,95],depth:[0,100],objectSize:[60,135],angle:[-75,75]};
const checkpoint=()=>{
 const snap=JSON.stringify(layout);
 if(snap!==moves.at(-1)){moves.push(snap);if(moves.length>60)moves.shift()}
 id('undo').disabled=false;
};
function anchors(){
 [...id('handles').children].forEach((button,i)=>{
   const p=layout[i];
   button.hidden=p.hidden;
   button.style.left=p.across+'%';button.style.bottom='calc('+(4+p.depth*.122)+'% - 16px)';
   button.setAttribute('aria-pressed',current===i);
 });
}
function arrange(){
 const on=editing&&swim;
 id('decorate').setAttribute('aria-pressed',on);
 id('handles').hidden=id('arrange').hidden=!on;
 if(!on){endMoves();return}
 id('prop').value=current;
 const p=layout[current];anchors();
 for(const name of fields){
   const input=id(name);input.value=p[name];input.disabled=p.hidden;
   id(name+'Value').textContent=p[name]+(name==='angle'?'°':'%');
 }
 id('removeProp').textContent=p.hidden?'Show':'Hide';
 id('undo').disabled=!moves.length;
}
function refresh(){arrange();repaint()}
const clamp=(name,v)=>Math.min(bounds[name][1],Math.max(bounds[name][0],Math.round(v)));
for(const name of fields){
 const input=id(name);
 [input.min,input.max]=bounds[name];
 input.onpointerdown=()=>{checkpoint();input.dataset.drag='yes'};
 input.onlostpointercapture=input.onpointerup=input.onpointercancel=input.onblur=()=>delete input.dataset.drag;
 input.oninput=()=>{
   if(!input.dataset.drag)checkpoint();
   layout[current][name]=clamp(name,Number(input.value));
   refresh();
 }
}
id('prop').oninput=e=>{current=Number(e.target.value);arrange()};
id('undo').onclick=()=>{endMoves();if(moves.length){layout=JSON.parse(moves.pop());refresh()}};
id('removeProp').onclick=()=>{endMoves();checkpoint();layout[current].hidden=!layout[current].hidden;refresh()};
id('resetObject').onclick=()=>{endMoves();checkpoint();layout[current]={...original[current]};refresh()};
id('done').onclick=()=>{editing=false;mode()};
id('decorate').onclick=()=>{if(!swim)goSwim();editing=!editing;mode()};
propNames.forEach((name,i)=>{
 id('prop').add(new Option(name,i));
 const h=document.createElement('button');h.textContent=i+1;h.setAttribute('aria-label','Move '+name);
 h.title=name+' · Drag or use arrow keys';id('handles').append(h);
 const selectItem=()=>{current=i;arrange()};h.onclick=selectItem;h.onfocus=selectItem;
 h.onkeydown=e=>{
   const delta={ArrowLeft:['across',-1],ArrowRight:['across',1],ArrowDown:['depth',-1],ArrowUp:['depth',1]}[e.key];
   if(!delta)return;
   e.preventDefault();e.stopPropagation();selectItem();checkpoint();
   const [key,sign]=delta;
   layout[i][key]=clamp(key,layout[i][key]+sign*(e.shiftKey?5:1));
   refresh();
 };
 let grab;
 // A pointer may still be held during keyboard navigation or a design import.
 cancelMoves.push(()=>{
   if(grab&&h.hasPointerCapture(grab.pointer))h.releasePointerCapture(grab.pointer);
   grab=null;
 });
 h.onpointerdown=e=>{
   if(!e.isPrimary)return;
   selectItem();
   grab={x:e.clientX,y:e.clientY,p:{...layout[i]},pointer:e.pointerId,moved:false};
   if(e.isTrusted)h.setPointerCapture(e.pointerId);
 };
 h.onpointermove=e=>{
   if(!grab||grab.pointer!==e.pointerId)return;
   if(!grab.moved){checkpoint();grab.moved=true}
   layout[i].across=clamp('across',grab.p.across+100*(e.clientX-grab.x)/panel.clientWidth);
   layout[i].depth=clamp('depth',grab.p.depth-(e.clientY-grab.y)/(.00122*panel.clientHeight));
   refresh()
 };
 h.onpointerup=h.onpointercancel=h.onlostpointercapture=()=>{grab=null};
});
function goSwim(){
  selected=-1;swim=true;yaw=-.075;pitch=-.075;
  panel.classList.remove('solo');
  for(const b of id('nav').children)b.setAttribute('aria-pressed',false);
  mode()
}
function props(c,W,H){
 const order=layout.map((_,i)=>i).sort((a,b)=>layout[b].depth-layout[a].depth);
 for(const i of order){
   const p=layout[i];if(p.hidden)continue;
   const x=W*p.across/100,y=H*(.96-p.depth*.00122);
   const u=Math.min(H*.121,W*.08)*p.objectSize/100*(1.14-p.depth*.0038);
   c.save();c.translate(x,y);c.scale(u,u);
   c.fillStyle='rgba(4,16,40,.47)';c.beginPath();c.ellipse(0,.018,1.06,.153,-.03,0,Math.PI*2);c.fill();
   if(lagoon.active())lagoon.piece(c,i,p.angle,dark);
   else if(!(hasPaint&&matchScene&&!flat&&habitat===1&&decor[artMode]))
     c.drawImage(objectImage(i,p.angle,dark),-1.61,-3.22*.82,3.22,3.22);
   c.restore();
 }
}
