// Each style uses the original simulation, positions, wardrobe and design code.
let paintedReady=Promise.resolve(),artMode='hd',hasPaint=false;
const artButtons=['classic','hd'];
let schools={},horizons={},decor={},matchScene=true;
const settings=['Moonbell Reef','Moonbell Reef'];
function refreshStudy(){
  for(const name of artButtons){
    id(name).disabled=flat||!hasPaint;
    id(name).setAttribute('aria-pressed',!flat&&name===artMode);
  }
  id('matchCaption').textContent='HD scenery';
  id('match').checked=matchScene&&artMode==='hd'&&lagoon.ready()&&!flat;
  id('match').disabled=flat||!hasPaint||!lagoon.ready()||artMode!=='hd';
  id('habitat').options[1].textContent=settings[!flat&&hasPaint&&matchScene?artButtons.indexOf(artMode):0];
  id('status').textContent=flat?'2D preview':hasPaint?'Art style':'Loading art…';
}
for(const name of artButtons)id(name).onclick=()=>{
  artMode=name;refreshStudy();repaint();
};
id('match').onchange=()=>{matchScene=id('match').checked;refreshStudy();repaint()};
window.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.metaKey||e.altKey||modal.open||id('reefLens').open||e.target.matches('input,select,textarea'))return;
  if(/^[12]$/.test(e.key))id(artButtons[Number(e.key)-1]).click();
});
function binary(s){
  if(Uint8Array.fromBase64)return Uint8Array.fromBase64(s);
  const str=atob(s),buf=new Uint8Array(str.length);
  for(let j=0;j<buf.length;j++)buf[j]=str.charCodeAt(j);
  return buf;
}
async function unpack(s){
  const stream=new Blob([binary(s)]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream).arrayBuffer();
}
const fine=/*FINE*/;
function loadRefined(){
  hasPaint=false;
  const classic=fish;
  const current=()=>classic===fish&&!gl.isContextLost();
  paintedReady=(async()=>{
    const hd=[];
    for(const bytes of fine){
      const geometry=await unpack(bytes);
      if(!current())return;
      hd.push(load(geometry))
    }
    if(!current())return;
    schools={classic,hd};hasPaint=true;refreshStudy();repaint()
  })().catch(e=>{
    if(!current())return;
    artMode='classic';hasPaint=false;refreshStudy();repaint();
    id('status').textContent='Moonbell only';console.error(e)
  })
}
