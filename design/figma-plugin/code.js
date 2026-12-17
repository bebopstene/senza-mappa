// Senza Mappa · costruttore dei flussi v2 (plugin di sviluppo, si lancia una volta)
// Scritto da Claude il 13/12/2026 a partire dal codice SwiftUI in ios-v2/.
// Rilanciarlo è sicuro: rifà solo le sezioni 3-7 incomplete (dove le hai messe) e la pagina "Mappa e handoff".

const VID={corallo:"VariableID:3:7",lilla:"VariableID:3:8",senape:"VariableID:3:9",rosa:"VariableID:3:10",acido:"VariableID:3:11",blu:"VariableID:3:12",verde:"VariableID:3:13",crema:"VariableID:3:14",inchiostro:"VariableID:3:15",viola:"VariableID:3:16",grigio:"VariableID:3:17",bianco:"VariableID:3:18"};
const HX={corallo:"FF6B57",lilla:"B79CF2",senape:"E0B422",rosa:"F78FB3",acido:"C6F432",blu:"2F4FE0",verde:"1A6B3C",crema:"F4ECDD",inchiostro:"141414",viola:"8E6CF5",grigio:"5E5A52",bianco:"FFFFFF"};
const CID={arc:"4:237",stella:"5:78",adesivo:"5:80",btn:"5:88",pill:"5:89",link:"5:91",pallino:"5:95",spunta:"5:99",header:"6:3",sel:"6:18",opz:"6:29",tessera:"6:30",biglietto:"6:35",campo:"6:41",dots:"6:55",status:"6:56",home:"6:67"};
const ICID={"chevron-left":"5:4","x":"5:7","check":"5:10","camera":"5:14","pin":"5:18","carte":"5:22","plus":"5:25","menu":"5:30","bandiera":"5:33","condividi":"5:36","stella":"5:39","lucchetto":"5:43","mappa":"5:47","lampadina":"5:50","aiuto":"5:55","orologio":"5:59","persona":"5:63","freccia-dx":"5:66","tazza":"5:70","wc":"5:75"};
const GRAIN="9fac34d01483ca77a43714b39cd77e3768f3f21c";
const rgb=h=>({r:parseInt(h.slice(0,2),16)/255,g:parseInt(h.slice(2,4),16)/255,b:parseInt(h.slice(4,6),16)/255});
const V={}, K={}, IC={};
const STYLED=[]; let STYLES={};
// i nodi Figma non accettano proprietà nuove: i riferimenti extra stanno qui
const EX=new Map(); const ex=n=>{ let o=EX.get(n.id); if(!o){ o={}; EX.set(n.id,o);} return o; };
let solid=(k,op)=>{const p={type:'SOLID',color:rgb(HX[k])}; if(op!=null) p.opacity=op; return p;};

async function initLib(){
  for (const k in VID){ const v=await figma.variables.getVariableByIdAsync(VID[k]); if(v) V[k]=v; }
  solid=(k,op)=>{ let p={type:'SOLID',color:rgb(HX[k])}; if(V[k]) p=figma.variables.setBoundVariableForPaint(p,'color',V[k]); if(op!=null) p=Object.assign({},p,{opacity:op}); return p; };
  for (const s of ["Medium","SemiBold","Bold","ExtraBold","Black"]) await figma.loadFontAsync({family:"Rubik",style:s});
  for (const s of await figma.getLocalTextStylesAsync()) STYLES[s.name]=s;
  for (const k in CID){ const n=await figma.getNodeByIdAsync(CID[k]); if(!n) throw new Error("Manca il componente "+k+" ("+CID[k]+") nella pagina Fondamenta"); K[k]=n; }
  for (const k in ICID){ IC[k]=await figma.getNodeByIdAsync(ICID[k]); }
}

// icone in più, create una volta sola nella pagina Fondamenta
const NUOVE_ICONE={
 "casa":'<path d="M3.5 11L12 3.5 20.5 11v9a1 1 0 01-1 1h-5v-6h-5v6h-5a1 1 0 01-1-1z" fill="#141414"/>',
 "chevron-destra":'<path d="M9 6l6 6-6 6" stroke="#141414" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
 "condividi-posizione":'<path d="M12 2.5a7 7 0 017 7c0 5.2-7 12-7 12s-7-6.8-7-12a7 7 0 017-7z" fill="#141414"/><circle cx="12" cy="9.5" r="2.8" fill="#F4ECDD"/>',
 "telefono":'<path d="M6.5 3h3l1.5 4.5-2 1.5a11 11 0 005.5 5.5l1.5-2 4.5 1.5v3a2 2 0 01-2 2A16 16 0 014.5 5a2 2 0 012-2z" fill="#141414"/>',
};
async function iconeExtra(fond){
  for (const [n,svg] of Object.entries(NUOVE_ICONE)){
    let c=fond.findOne(x=>x.type==="COMPONENT"&&x.name==="Icona/"+n);
    if(!c){ const f=figma.createNodeFromSvg(`<svg width="24" height="24" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">${svg}</svg>`);
      c=figma.createComponent(); c.resize(24,24); c.fills=[]; c.name="Icona/"+n; fond.appendChild(c);
      for (const ch of [...f.children]) { c.appendChild(ch); ch.constraints={horizontal:"SCALE",vertical:"SCALE"}; }
      f.remove();
      for (const nd of c.findAll(x=>x.type==="VECTOR"||x.type==="ELLIPSE")){ if(nd.fills.length){const cc=nd.fills[0].color; nd.fills=[solid(cc.r>0.5?'crema':'inchiostro')];} if(nd.strokes.length){nd.strokes=[solid('inchiostro')];} }
      c.x=1500+ (Object.keys(NUOVE_ICONE).indexOf(n))*48; c.y=96; }
    IC[n]=c;
  }
}

const recolor=(node,k)=>{ if(!k) return; for (const n of node.findAll(x=>x.type==="TEXT"||x.type==="VECTOR")){ if(n.type==="TEXT") n.fills=[solid(k)]; else { if(n.fills&&n.fills.length) n.fills=[solid(k)]; if(n.strokes&&n.strokes.length) n.strokes=[solid(k)]; } } };
const txt=(chars,{style,font,size,color='inchiostro',upper,align,lh,ls}={})=>{const t=figma.createText();
  if(style){ const s=STYLES[style]; t.fontName=s.fontName; t.fontSize=s.fontSize; t.lineHeight=s.lineHeight; t.letterSpacing=s.letterSpacing; t.textCase=s.textCase; STYLED.push([t,s.id]); }
  else { t.fontName={family:"Rubik",style:font||"Medium"}; t.fontSize=size||17; if(lh) t.lineHeight={unit:"PERCENT",value:lh}; if(ls!=null) t.letterSpacing={unit:"PERCENT",value:ls}; if(upper) t.textCase="UPPER"; }
  t.characters=chars; t.fills=[solid(color)]; if(align) t.textAlignHorizontal=align; return t;};
const AL=(dir,o={})=>{const f=figma.createFrame(); f.layoutMode=dir; f.primaryAxisSizingMode="AUTO"; f.counterAxisSizingMode="AUTO"; f.fills=[]; f.clipsContent=false; for(const k in o) f[k]=o[k]; return f;};
const add=(p,n,fill=true)=>{p.appendChild(n); if(fill&&p.layoutMode&&p.layoutMode!=="NONE"){ try{ if(p.layoutMode==="VERTICAL") n.layoutSizingHorizontal="FILL"; else n.layoutSizingHorizontal="FILL"; }catch(e){} if(n.type==="TEXT"){n.textAutoResize="HEIGHT";} } return n;};
const fixedAL=(dir,w,h,o={})=>{const f=AL(dir,o); f.primaryAxisSizingMode="FIXED"; f.counterAxisSizingMode="FIXED"; f.resize(w,h); return f;};
const T=(s,size,{align='LEFT',color='inchiostro'}={})=>txt(s,{font:"Black",size,upper:true,align,lh:92,ls:-2,color});
const O=(s,{color='inchiostro',align}={})=>txt(s,{style:"Occhiello",color,align});
const P=(s,{size=17,font="Medium",align='LEFT',color='inchiostro'}={})=>txt(s,{font,size,lh:130,align,color});
const spacer=(p,min=1)=>{const s=figma.createFrame(); s.fills=[]; s.name="spazio"; p.appendChild(s); s.resize(10,Math.max(min,1)); s.layoutGrow=1; s.layoutSizingHorizontal="FILL"; return s;};
const variant=(set,props)=>set.children.find(c=>Object.entries(props).every(([k,v])=>c.name.includes(k+"="+v)));
const setT=(i,name,val)=>{const k=Object.keys(i.componentProperties).find(x=>x.startsWith(name+"#")||x===name); if(k) i.setProperties({[k]:val});};
const btn=(label,{stile='Pieno',fill,ink,h,fs,upper,op}={})=>{const i=variant(K.btn,{Stile:stile}).createInstance(); setT(i,"Etichetta",label); if(fill) i.fills=[solid(fill,op)]; if(fill===null) i.fills=[]; const t=i.findOne(n=>n.type==="TEXT"); if(ink) t.fills=[solid(ink)]; if(fs) t.fontSize=fs; if(upper===false) t.textCase="ORIGINAL"; if(h) i.resize(349,h); i.name="Bottone · "+label; return i;};
const link=(label,ink)=>{const i=K.link.createInstance(); setT(i,"Etichetta",label); if(ink) recolor(i,ink); i.name="Link · "+label; return i;};
const pill=(label,{fill,ink,op}={})=>{const i=K.pill.createInstance(); setT(i,"Etichetta",label); if(fill) i.fills=[solid(fill,op)]; if(fill===null) i.fills=[]; if(ink) recolor(i,ink); i.name="Pillola · "+label; return i;};
const arc=(cap,occhi,{corpo,cappello,w=150,rot=0}={})=>{const i=variant(K.arc,{Cappello:cap,Occhi:occhi}).createInstance(); if(corpo) i.findOne(n=>n.name==="corpo").fills=[solid(corpo)]; if(cappello){const c=i.findOne(n=>n.name==="cappello"); if(c) c.fills=[solid(cappello)];} i.rescale(w/244); if(rot) i.rotation=-rot; i.name="Arcano · "+cap; return i;};
const stella=(s,fill,size=100,angle=-12,fs=17,ink)=>{const i=K.stella.createInstance(); setT(i,"Testo",s); i.findOne(n=>n.name==="stella").fills=[solid(fill)]; const t=i.findOne(n=>n.type==="TEXT"); t.fontSize=fs*100/size; if(ink) t.fills=[solid(ink)]; i.rescale(size/100); if(angle) i.rotation=-angle; i.name="Stella · "+s.replace(/\n/g," "); return i;};
const adesivo=(s,fill,angle=-8)=>{const i=K.adesivo.createInstance(); setT(i,"Testo",s); i.fills=[solid(fill)]; if(angle) i.rotation=-angle; return i;};
const header=(label,ink)=>{const i=K.header.createInstance(); setT(i,"Passo",label); if(ink){recolor(i,ink);} i.findOne(n=>n.name==="indietro").fills=[solid(ink||'inchiostro',0.12)]; return i;};
const ico=(n,size=24,color)=>{const i=IC[n].createInstance(); i.resize(size,size); if(color) recolor(i,color); return i;};
const box=(w,h,name="gruppo")=>{const f=figma.createFrame(); f.fills=[]; f.clipsContent=false; f.resize(w,h); f.name=name; return f;};
const at=(p,n,x,y)=>{p.appendChild(n); if(p.layoutMode&&p.layoutMode!=="NONE") n.layoutPositioning="ABSOLUTE"; n.x=x; n.y=y; return n;};
const circle=(d,fill,{stroke,sw=3,op}={})=>{const e=figma.createEllipse(); e.resize(d,d); e.fills=fill?[solid(fill,op)]:[]; if(stroke){e.strokes=[solid(stroke)]; e.strokeWeight=sw;} return e;};
const rect=(w,h,fill,{r=0,op,stroke,sw=3}={})=>{const e=figma.createRectangle(); e.resize(w,h); e.cornerRadius=r; e.fills=fill?[solid(fill,op)]:[]; if(stroke){e.strokes=[solid(stroke)]; e.strokeWeight=sw; e.strokeAlign="INSIDE";} return e;};
const card=(fill,{r=28,pad=16,gap=10,dir="VERTICAL",name="card",op}={})=>{const f=AL(dir,{name,itemSpacing:gap,paddingTop:pad,paddingBottom:pad,paddingLeft:pad,paddingRight:pad}); f.cornerRadius=r; f.fills=fill?[solid(fill,op)]:[]; return f;};
const row=(p,{gap=8,align="CENTER",between=false,name="riga"}={})=>{const r=AL("HORIZONTAL",{name,itemSpacing:gap,counterAxisAlignItems:align}); if(between) r.primaryAxisAlignItems="SPACE_BETWEEN"; add(p,r); return r;};
const topRow=(p,left,right,ink)=>{const r=row(p,{between:true,name:"testata"}); r.counterAxisSizingMode="FIXED"; r.resize(349,44); r.appendChild(O(left,{color:ink||'inchiostro'})); if(right) r.appendChild(typeof right==="string"?link(right,ink):right); return r;};
const nav=async(node,dest)=>{ if(!node||!dest) return; await node.setReactionsAsync([{trigger:{type:"ON_CLICK"},actions:[{type:"NODE",destinationId:dest.id,navigation:"NAVIGATE",transition:{type:"SMART_ANIMATE",easing:{type:"EASE_OUT"},duration:0.3},preserveScrollPosition:false}]}]); };

// schermo iPhone 393×852 (o più alto per i fogli che scorrono)
const screen=(parent,name,bg,{ink='inchiostro',grain=false,spacing=16,x=0,y=0,h=852,top=66}={})=>{
  const f=figma.createFrame(); parent.appendChild(f); f.name=name; f.resize(393,h); f.x=x; f.y=y; f.clipsContent=true; f.cornerRadius=44;
  f.fills=grain?[solid(bg),{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}]:[solid(bg)];
  f.layoutMode="VERTICAL"; f.primaryAxisSizingMode="FIXED"; f.counterAxisSizingMode="FIXED"; f.itemSpacing=spacing; f.paddingLeft=f.paddingRight=22; f.paddingTop=top; f.paddingBottom=42; f.counterAxisAlignItems="CENTER";
  const sb=K.status.createInstance(); f.appendChild(sb); sb.layoutPositioning="ABSOLUTE"; sb.x=0; sb.y=0; recolor(sb,ink);
  const hi=K.home.createInstance(); f.appendChild(hi); hi.layoutPositioning="ABSOLUTE"; hi.x=0; hi.y=h-34; recolor(hi,ink);
  return f;};
// foglio (sheet) sopra la schermata: fondo inchiostro, foglio con angoli 32 dall'alto
const sheet=(parent,name,bg,{grain=false,spacing=14,x=0,y=0,h=852,ink='inchiostro'}={})=>{
  const o=figma.createFrame(); parent.appendChild(o); o.name=name; o.resize(393,h); o.x=x; o.y=y; o.clipsContent=true; o.cornerRadius=44; o.fills=[solid('inchiostro')];
  const sb=K.status.createInstance(); o.appendChild(sb); sb.x=0; sb.y=0; recolor(sb,'crema');
  const f=figma.createFrame(); o.appendChild(f); f.name="foglio"; f.x=0; f.y=58; f.resize(393,h-58); f.topLeftRadius=32; f.topRightRadius=32; f.clipsContent=true;
  f.fills=grain?[solid(bg),{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}]:[solid(bg)];
  f.layoutMode="VERTICAL"; f.primaryAxisSizingMode="FIXED"; f.counterAxisSizingMode="FIXED"; f.itemSpacing=spacing; f.paddingLeft=f.paddingRight=22; f.paddingTop=22; f.paddingBottom=42; f.counterAxisAlignItems="CENTER";
  const g=rect(36,5,ink,{r:3,op:0.25}); at(f,g,178.5,7);
  const hi=K.home.createInstance(); f.appendChild(hi); hi.layoutPositioning="ABSOLUTE"; hi.x=0; hi.y=h-58-34; recolor(hi,ink);
  ex(f).outer=o; return f;};
const dim=(f,op=0.55)=>{const r=rect(393,f.height,'inchiostro',{op}); r.name="velo"; at(f,r,0,0); return r;};

const arrow=async(sec,a,b,label,{via,lift=70,dx1=0,dx2=0}={})=>{const v=figma.createVector(); sec.appendChild(v); let pts;
  if(via==="down"){ const x1=a.x+a.width/2+dx1, y1=a.y+a.height, x2=b.x+b.width/2+dx2, y2=b.y; const my=(y1+y2)/2; pts=Math.abs(x1-x2)<1?[[x1,y1+12],[x2,y2-12]]:[[x1,y1+12],[x1,my],[x2,my],[x2,y2-12]]; }
  else if(via==="up"){ const x1=a.x+a.width, y1=a.y+a.height/2, x2=b.x+b.width/2+dx2, y2=b.y+b.height; pts=[[x1+12,y1],[x2,y1],[x2,y2+12]]; }
  else if(via==="under"){ const x1=a.x+a.width/2+dx1, y1=a.y+a.height, x2=b.x+b.width/2+dx2, y2=b.y+b.height; const yy=Math.max(y1,y2)+lift; pts=[[x1,y1+12],[x1,yy],[x2,yy],[x2,y2+12]]; }
  else if(via==="over"){ const x1=a.x+a.width/2+dx1, y1=a.y, x2=b.x+b.width/2+dx2, y2=b.y; const yy=Math.min(y1,y2)-lift; pts=[[x1,y1-12],[x1,yy],[x2,yy],[x2,y2-12]]; }
  else { const y=Math.max(a.y,b.y)+200; pts=[[a.x+a.width+14,y],[b.x-14,y]]; }
  const minx=Math.min(...pts.map(p=>p[0])), miny=Math.min(...pts.map(p=>p[1]));
  await v.setVectorNetworkAsync({vertices:pts.map((p,i)=>({x:p[0]-minx,y:p[1]-miny,strokeCap:i===pts.length-1?"ARROW_LINES":"ROUND",strokeJoin:"ROUND"})),segments:pts.slice(1).map((_,i)=>({start:i,end:i+1}))});
  v.x=minx; v.y=miny; v.strokes=[solid('inchiostro')]; v.strokeWeight=5; v.name="Freccia · "+(label||"");
  if(label){const t=txt(label,{font:"Bold",size:20}); sec.appendChild(t); const k=Math.floor((pts.length-1)/2); const m1=pts[k], m2=pts[k+1]; t.x=(m1[0]+m2[0])/2-t.width/2; t.y=(m1[1]+m2[1])/2-34; if(via==="down"||via==="up"){t.x=(m1[0]+m2[0])/2+14; t.y=(m1[1]+m2[1])/2-12;} if(via==="over"||via==="under"){t.y=(m1[1]+m2[1])/2-(via==="over"?30:-8);} t.name="Etichetta freccia";}
  return v;};
const section=(name,x,y)=>{const s=figma.createSection(); s.name=name; s.x=x; s.y=y; s.fills=[{type:'SOLID',color:rgb('DDD3C1')}]; return s;};
const sectionTitle=(sec,num,title,sub)=>{const a=T(num+" · "+title,72); sec.appendChild(a); a.x=100; a.y=60; const b=P(sub,{size:24}); sec.appendChild(b); b.x=100; b.y=150; b.resize(2400,b.height); b.textAutoResize="HEIGHT"; return [a,b];};
const nota=(sec,x,y,title,righe,w=900)=>{const f=AL("VERTICAL",{name:"Nota di handoff",itemSpacing:12,paddingTop:28,paddingBottom:28,paddingLeft:28,paddingRight:28}); sec.appendChild(f); f.x=x; f.y=y; f.cornerRadius=32; f.fills=[solid('bianco')]; f.strokes=[solid('inchiostro')]; f.strokeWeight=3; f.resize(w,100); f.primaryAxisSizingMode="AUTO"; f.counterAxisSizingMode="FIXED";
  add(f,O("Handoff")); add(f,T(title,30)); for(const r of righe){ const isH=r.startsWith("# "); add(f, isH?txt(r.slice(2),{font:"ExtraBold",size:18}):P("• "+r,{size:16})); } return f;};
const etichetta=(sec,s,x,y,w=393)=>{const t=txt(s,{font:"ExtraBold",size:20}); sec.appendChild(t); t.x=x; t.y=y; t.resize(w,t.height); t.textAutoResize="HEIGHT"; t.name="Nota schermata"; return t;};

// pezzi ricorrenti
const polyline=(parent,pts,{color='inchiostro',w=6,dash,cap="ROUND"}={})=>{const v=figma.createVector(); parent.appendChild(v); v.vectorPaths=[{windingRule:"NONE",data:"M "+pts.map(p=>p.join(" ")).join(" L ")}]; v.strokes=[solid(color)]; v.strokeWeight=w; v.strokeCap=cap; v.strokeJoin="ROUND"; if(dash) v.dashPattern=dash; v.fills=[]; return v;};
// mappa finta (Apple Maps non si può disegnare qui): strade bianche su fondo chiaro
const mappaFinta=(w,h,{stile="muted",name="mappa (finta)"}={})=>{const m=figma.createFrame(); m.name=name; m.resize(w,h); m.clipsContent=true;
  const base= stile==="imagery"? "3E4A36" : stile==="standard"? "EAE6DC" : "ECE8DF";
  m.fills=[{type:'SOLID',color:rgb(base)}];
  if(stile==="imagery"){ for (const [x,y,ww,hh,c] of [[-20,40,160,120,"4F5D44"],[180,-10,200,150,"566349"],[40,260,220,170,"47543D"],[260,300,180,200,"5B6A4E"],[-30,520,200,160,"505E45"],[230,560,190,160,"44513B"]]){const r=figma.createRectangle(); m.appendChild(r); r.resize(ww,hh); r.x=x*w/393; r.y=y*h/852; r.fills=[{type:'SOLID',color:rgb(c)}]; r.rotation=12;} }
  else { const park=figma.createRectangle(); m.appendChild(park); park.resize(w*0.38,h*0.16); park.x=w*0.52; park.y=h*0.18; park.cornerRadius=18; park.fills=[{type:'SOLID',color:rgb("CFE3B8")}]; park.name="parco"; }
  const roads=[[[-20,0.22],[1.1,0.30],18],[[0.15,-0.1],[0.32,1.1],16],[[-0.1,0.62],[1.1,0.55],14],[[0.7,-0.1],[0.62,1.1],16],[[-0.1,0.86],[0.6,0.98],10],[[0.45,0.2],[1.1,0.8],10],[[-0.1,0.42],[0.5,0.36],8],[[0.35,0.7],[0.9,1.1],8]];
  for (const [a,b,sw] of roads){ const v=figma.createVector(); m.appendChild(v); const ax=a[0]<-1?-20:a[0]*w; v.vectorPaths=[{windingRule:"NONE",data:`M ${ax} ${a[1]*h} L ${b[0]*w} ${b[1]*h}`}]; v.strokes=[{type:'SOLID',color:rgb(stile==="imagery"?"6F7863":"FFFFFF")}]; v.strokeWeight=sw; v.strokeCap="ROUND"; v.name="strada"; }
  return m;};
const timbro=(titolo,sotto,fill)=>{const f=AL("VERTICAL",{name:"Timbro · "+titolo,itemSpacing:6,paddingTop:18,paddingBottom:18,paddingLeft:24,paddingRight:24,counterAxisAlignItems:"CENTER"}); f.cornerRadius=30; f.fills=[solid(fill)]; f.strokes=[solid('bianco')]; f.strokeWeight=6; f.strokeAlign="OUTSIDE";
  f.appendChild(txt(titolo,{font:"Black",size:34,upper:true,align:"CENTER"})); const s=txt(sotto,{font:"SemiBold",size:16,align:"CENTER"}); f.appendChild(s); s.textAutoResize="HEIGHT"; s.resize(260,s.height); f.rotation=5; return f;};
const barraAnnulla=(testo,azione="Annulla",sec="5 s")=>{const b=fixedAL("HORIZONTAL",361,62,{name:"Barra annulla",counterAxisAlignItems:"CENTER",itemSpacing:12,paddingLeft:20,paddingRight:8}); b.cornerRadius=31; b.fills=[solid('inchiostro')]; b.clipsContent=true;
  const pr=rect(240,62,'crema',{r:31,op:0.12}); at(b,pr,0,0); pr.name="tempo che resta";
  const t=txt(testo,{font:"Bold",size:17,color:'crema'}); b.appendChild(t); t.layoutSizingHorizontal="FILL";
  const p=AL("HORIZONTAL",{name:"azione",itemSpacing:6,paddingTop:10,paddingBottom:10,paddingLeft:16,paddingRight:16,counterAxisAlignItems:"CENTER"}); p.cornerRadius=999; p.fills=[solid('acido')]; p.appendChild(txt(azione.toUpperCase(),{font:"Black",size:16})); p.appendChild(txt(sec,{font:"Bold",size:15})); b.appendChild(p); return b;};
// ---------- correzioni ai componenti e alle sezioni 1-2 ----------
async function correzioni(flussi){
  // 1. colori dei componenti: il colore "grezzo" sotto la variabile era nero e a volte vinceva
  const fond=await figma.getNodeByIdAsync("3:4"); await fond.loadAsync();
  const byId={}; for (const k in VID) byId[VID[k]]=HX[k];
  const fixPaints=arr=>{let ch=false; const out=arr.map(p=>{ if(p.type==="SOLID"&&p.boundVariables&&p.boundVariables.color&&byId[p.boundVariables.color.id]){ ch=true; return Object.assign({},p,{color:rgb(byId[p.boundVariables.color.id])}); } return p;}); return ch?out:null;};
  let n=0;
  for (const node of fond.findAll(()=>true)){
    try{ if("fills" in node && Array.isArray(node.fills)){const f=fixPaints(node.fills); if(f){node.fills=f; n++;}} }catch(e){}
    try{ if("strokes" in node && Array.isArray(node.strokes)){const f=fixPaints(node.strokes); if(f){node.strokes=f;}} }catch(e){}
  }
  // 2. cerchio "indietro" e selettore: trasparenza esplicita sul componente
  const ind=K.header.findOne(x=>x.name==="indietro"); if(ind) ind.fills=[solid('inchiostro',0.12)];
  for (const c of K.sel.children){ c.fills=[solid('inchiostro',0.12)]; const att=c.name.endsWith("1")?1:2;
    for (const i of [1,2]){ const v=c.findOne(x=>x.name==="voce "+i); if(!v) continue; v.fills= i===att?[solid('inchiostro')]:[]; const t=v.findOne(x=>x.type==="TEXT"); if(t) t.fills=[solid(i===att?'crema':'inchiostro')]; } }
  // 3. istanze già messe nelle sezioni 1-2: stesso trattamento
  for (const s of flussi.children.filter(x=>x.type==="SECTION")){
    for (const node of s.findAll(()=>true)){
      try{ if("fills" in node && Array.isArray(node.fills)){const f=fixPaints(node.fills); if(f) node.fills=f;} }catch(e){}
      if(node.type==="INSTANCE"&&node.name==="Testata passo"){ const b=node.findOne(x=>x.name==="indietro"); const t=node.findOne(x=>x.type==="TEXT"); const crema=t&&t.fills[0]&&t.fills[0].color&&t.fills[0].color.r>0.9; if(b) b.fills=[solid(crema?'crema':'inchiostro',0.12)]; }
    }
  }
  // 4. la nota dell'Avvio stava sotto una freccia: la sposto nello spazio libero
  const avvio=flussi.children.find(x=>x.type==="SECTION"&&x.name.startsWith("2 · "));
  if(avvio){ const nt=avvio.findOne(x=>x.name==="Nota di handoff"); if(nt){ nt.x=100+2*553; nt.y=320+852+260; } }
  return n;
}

// ---------- 3 · Camminata e checkpoint ----------
function giro(sec,name,x,y,{punti=12,segnati=5,ora="0:42:17",modo="promemoria",amici=true}={}){
  const f=screen(sec,name,"acido",{spacing:12,x,y});
  const top=row(f,{gap:10,name:"intestazione"});
  const casa=fixedAL("HORIZONTAL",44,44,{name:"casa",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); casa.cornerRadius=22; casa.fills=[solid('inchiostro',0.12)]; casa.appendChild(ico("casa",18)); top.appendChild(casa);
  const tv=AL("VERTICAL",{name:"punti e timer"}); tv.appendChild(O(`Alla cieca · ${punti} punti`)); tv.appendChild(txt(ora,{font:"Black",size:26})); top.appendChild(tv); tv.layoutSizingHorizontal="FILL";
  const menu=AL("HORIZONTAL",{name:"Menu",paddingLeft:18,paddingRight:18,counterAxisAlignItems:"CENTER",primaryAxisAlignItems:"CENTER"}); menu.counterAxisSizingMode="FIXED"; menu.resize(80,44); menu.primaryAxisSizingMode="AUTO"; menu.cornerRadius=22; menu.fills=[solid('inchiostro')]; menu.appendChild(txt("Menu",{font:"ExtraBold",size:17,color:'acido'})); top.appendChild(menu);
  spacer(f);
  add(f,T("Dove siamo?\nNon si sa.",44,{align:'CENTER'}));
  const g=box(349,120,"banda bendata"); add(f,g);
  at(g,arc('berretto','benda',{w:92,corpo:'senape',rot:-8}),amici?40:70,40); at(g,arc('cappuccio','benda',{w:112}),amici?118:160,14); if(amici) at(g,arc('fascia','benda',{w:92,rot:8}),214,36);
  add(f,P(`${segnati} punti segnati · il timer non si ferma mai`,{size:15,font:"SemiBold",align:'CENTER'}));
  spacer(f);
  if(modo!=="mano"){ const st=AL("HORIZONTAL",{name:"stato promemoria",itemSpacing:6,paddingTop:8,paddingBottom:8,paddingLeft:14,paddingRight:14,counterAxisAlignItems:"CENTER"}); st.cornerRadius=999; st.fills=[solid('crema',0.7)]; st.appendChild(circle(10,'verde')); st.appendChild(txt(modo==="automatici"?"Auto · ultimo alle 16:40 · prossimo alle 16:50":"Ogni 10' · ultimo alle 16:40 · prossimo alle 16:50",{font:"SemiBold",size:15})); f.appendChild(st); }
  const cp=add(f,btn("Checkpoint",{h:96,fs:34}));
  const so=add(f,btn("Sosta",{fill:'corallo',ink:'inchiostro',fs:24}));
  const r=AL("HORIZONTAL",{name:"passante e chiudi",itemSpacing:10,paddingTop:18}); add(f,r);
  const pa=pill("Passante"); r.appendChild(pa); pa.layoutSizingHorizontal="FILL";
  const ch=pill("Chiudi",{fill:null}); ch.strokes=[solid('inchiostro')]; ch.strokeWeight=3; r.appendChild(ch); ch.layoutSizingHorizontal="FILL";
  ex(f).parti={menu,cp,so,pa,ch}; return f;}
function cartaCentrale(f,{top=220,name="pannello"}={}){ const c=AL("VERTICAL",{name,itemSpacing:14,paddingTop:24,paddingBottom:24,paddingLeft:24,paddingRight:24,counterAxisAlignItems:"CENTER"}); c.cornerRadius=32; c.fills=[solid('crema')]; at(f,c,22,top); c.resize(349,100); c.primaryAxisSizingMode="AUTO"; c.counterAxisSizingMode="FIXED"; return c;}
function spinner(){ const g=box(44,44,"attesa"); const a=circle(40,null,{stroke:'inchiostro',sw:5}); a.opacity=0.2; at(g,a,2,2); const b=figma.createEllipse(); b.resize(40,40); b.fills=[]; b.strokes=[solid('inchiostro')]; b.strokeWeight=5; b.arcData={startingAngle:-1.57,endingAngle:0.6,innerRadius:0}; at(g,b,2,2); return g; }
function conTimbro(sec,name,x,y,titolo,sotto,fill,barra,az="Annulla",s="5 s"){
  const f=giro(sec,name,x,y);
  const t=timbro(titolo,sotto,fill); at(f,t,50,300);
  const b=barraAnnulla(barra,az,s); at(f,b,16,852-34-12-62);
  return f;}
function riga(titolo,nota,fill){ const r=AL("HORIZONTAL",{name:"Riga · "+titolo,counterAxisAlignItems:"CENTER",itemSpacing:8,paddingTop:18,paddingBottom:18,paddingLeft:18,paddingRight:18}); r.cornerRadius=24; r.fills=[solid(fill)]; const t=txt(titolo,{font:"ExtraBold",size:19}); r.appendChild(t); t.layoutSizingHorizontal="FILL"; if(nota) r.appendChild(txt(nota,{font:"Bold",size:16})); r.appendChild(ico("chevron-destra",16)); return r;}

async function sezioneCamminata(flussi,Y0){
  const sec=section("3 · Camminata alla cieca e checkpoint",0,Y0); flussi.appendChild(sec);
  sectionTitle(sec,"3","Camminata alla cieca e checkpoint","Il giro in corso: nessuna mappa, solo il timer e i punti. Checkpoint con timbro e Annulla 5 s, stati del GPS, menu, squadra, regole, passante. Codice: Walk/CamminataView.swift, Walk/MenuGiro.swift, Walk/Timbro.swift");
  const Y=400, Y2=Y+852+260, X=i=>100+i*553;
  const g=giro(sec,"3.1 Giro in corso",X(0),Y);
  // cerco la posizione
  const c1=giro(sec,"3.2 Cerco la posizione",X(1),Y); dim(c1); { const c=cartaCentrale(c1,{top:250}); c.appendChild(spinner()); add(c,T("Cerco la\nposizione…",36,{align:'CENTER'})); add(c,P("Al massimo 10 secondi.",{align:'CENTER'})); c.appendChild(link("Annulla")); }
  const c2=giro(sec,"3.2b Posizione incerta",X(1),Y2); dim(c2); { const c=cartaCentrale(c2,{top:150}); c.appendChild(arc('bombetta','grandi',{w:110,corpo:'lilla'})); add(c,T("Posizione\nincerta",36,{align:'CENTER'})); add(c,P("Precisione 85 m. Prova all'aperto, lontano dai palazzi.",{align:'CENTER'})); add(c,btn("Riprova")); add(c,btn("Salva e riprova dopo",{stile:'Contorno',fs:18})); c.appendChild(link("Annulla")); }
  const t1=conTimbro(sec,"3.3 Checkpoint +2",X(2),Y,"Checkpoint +2","Salvato sul telefono.","acido","Checkpoint salvato");
  const t2=conTimbro(sec,"3.3b Troppo vicino",X(2),Y2,"Troppo vicino","Meno di 200 m dall'ultimo. Salvato, 0 punti.","senape","0 punti");
  const t3=conTimbro(sec,"3.3c In sospeso",X(3),Y2,"In sospeso","L'ora è salvata. Ritentiamo da soli quando torni nell'app.","lilla","Salvato in sospeso");
  // menu
  const m=sheet(sec,"3.4 Menu",'senape',{x:X(3),y:Y,spacing:10,h:1010});
  topRow(m,"Menu","Chiudi");
  add(m,riga("Mi sono perso","−15","rosa")); add(m,riga("Mappa nella nebbia","Pro","crema")); const rSq=add(m,riga("Squadra","aggiungi qualcuno","crema"));
  { const c=card('lilla',{r:26,name:"Checkpoint"}); add(m,c); add(c,txt("Checkpoint",{font:"ExtraBold",size:20}));
    const r=AL("HORIZONTAL",{itemSpacing:6}); add(c,r); for (const [l,on] of [["A mano",false],["5'",false],["10'",true],["15'",false]]){ const p=pill(l,{fill:on?'inchiostro':'bianco',ink:on?'crema':null}); r.appendChild(p); p.layoutSizingHorizontal="FILL"; }
    const au=AL("HORIZONTAL",{name:"Automatici",paddingTop:12,paddingBottom:12,paddingLeft:16,paddingRight:16,counterAxisAlignItems:"CENTER"}); au.cornerRadius=999; au.fills=[solid('bianco')]; add(c,au); const at1=txt("Automatici",{font:"Bold",size:17}); au.appendChild(at1); at1.layoutSizingHorizontal="FILL"; const pro=AL("HORIZONTAL",{paddingLeft:10,paddingRight:10,paddingTop:4,paddingBottom:4}); pro.cornerRadius=999; pro.fills=[solid('rosa')]; pro.appendChild(txt("Pro",{font:"Black",size:14})); au.appendChild(pro);
    add(c,P("Il promemoria è una notifica che vibra. Si cambia quando vuoi.",{size:15})); }
  { const c=card('crema',{r:26,dir:"HORIZONTAL",name:"Schermo sempre acceso"}); c.counterAxisAlignItems="CENTER"; add(m,c); const tv=AL("VERTICAL",{itemSpacing:2}); c.appendChild(tv); tv.layoutSizingHorizontal="FILL"; tv.appendChild(txt("Schermo sempre acceso",{font:"ExtraBold",size:18})); const s2=txt("Comodo, ma la batteria cala in fretta.",{font:"Medium",size:15}); tv.appendChild(s2);
    const sw=fixedAL("HORIZONTAL",51,31,{name:"interruttore (spento)",paddingLeft:2,paddingRight:2,counterAxisAlignItems:"CENTER"}); sw.cornerRadius=16; sw.fills=[solid('inchiostro',0.16)]; sw.appendChild(circle(27,'bianco')); c.appendChild(sw); }
  add(m,riga("Annulla ultimo punto",null,"crema")); const rRe=add(m,riga("Regole","?","crema"));
  // squadra
  const sq=sheet(sec,"3.5 Squadra",'corallo',{x:X(4),y:Y});
  topRow(sq,"Squadra","Fatto"); add(sq,T("Chi c'è?",54));
  for (const n of ["Giulia","Marco"]){ const r=AL("HORIZONTAL",{name:n,counterAxisAlignItems:"CENTER",paddingTop:8,paddingBottom:8,paddingLeft:18,paddingRight:8}); r.cornerRadius=999; r.fills=[solid('crema')]; add(sq,r); const t=txt(n,{font:"ExtraBold",size:19}); r.appendChild(t); t.layoutSizingHorizontal="FILL"; const x=fixedAL("HORIZONTAL",36,36,{primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); x.appendChild(ico("x",16)); r.appendChild(x); }
  { const r=AL("HORIZONTAL",{itemSpacing:8,counterAxisAlignItems:"CENTER"}); add(sq,r); const cp=K.campo.createInstance(); setT(cp,"Testo","Nome o soprannome"); r.appendChild(cp); cp.layoutSizingHorizontal="FILL"; r.appendChild(pill("Aggiungi",{fill:'inchiostro',ink:'crema'})); }
  add(sq,P("Dalla 4ª persona serve il premium.",{font:"Bold"}));
  // regole
  const re=sheet(sec,"3.6 Regole",'lilla',{x:X(5),y:Y,spacing:12,h:1080});
  topRow(re,"Regole","Chiudi"); add(re,T("Come si\nfanno punti",44));
  for (const [v,t] of [["Checkpoint","+2 se è ad almeno 200 m dall'ultimo punto"],["Sosta","+5 per ogni posto dove vi fermate"],["Km a piedi","+3 per km, calcolati alla fine"],["Passante","0 punti, ma è il modo più nobile"],["Indizio","−5, al massimo 3 a giro (premium)"],["Mappa 30 s","−15"],["Sono in difficoltà","Mappa gratis, finché serve"]]){ const c=card('crema',{r:22,gap:2,name:v}); add(re,c); add(c,txt(v,{font:"ExtraBold",size:19})); add(c,txt(t,{font:"Medium",size:16})); }
  add(re,P("Niente mappa durante il giro. Il timer non si ferma mai. Alla chiusura si scopre tutto.",{size:16}));
  // passante
  const pa=sheet(sec,"3.7 Passante",'crema',{grain:true,x:X(6),y:Y});
  add(pa,O("Passante",{align:'CENTER'})); pa.appendChild(arc('bombetta','tondi',{w:130})); add(pa,T("Chi ha\nchiesto?",44,{align:'CENTER'})); add(pa,P("Il modo più nobile di orientarsi. Vale 0 punti, ma resta sulla mappa finale.",{align:'CENTER'}));
  spacer(pa); const pIo=add(pa,pill("Io",{fill:'bianco'})); add(pa,pill("Giulia",{fill:'bianco'})); add(pa,pill("Marco",{fill:'bianco'})); pa.appendChild(link("Lascia stare"));
  const t4=conTimbro(sec,"3.7b Passante salvato",X(6),Y2,"Passante","0 punti, ma tanto onore.","crema","Passante salvato");
  // frecce
  await arrow(sec,g,c1,"Checkpoint"); await arrow(sec,c1,t1,"Posizione ok");
  await arrow(sec,c1,c2,"Precisione > 50 m",{via:"down"}); await arrow(sec,t1,t2,"Meno di 200 m",{via:"down"}); await arrow(sec,t2,t3,"Senza GPS");
  await arrow(sec,g,ex(m).outer,"Menu",{via:"over",lift:60,dx1:-60}); await arrow(sec,ex(m).outer,ex(sq).outer,"Squadra"); await arrow(sec,ex(m).outer,ex(re).outer,"Regole",{via:"over",lift:60,dx1:60});
  await arrow(sec,g,ex(pa).outer,"Passante",{via:"over",lift:150,dx1:60}); await arrow(sec,ex(pa).outer,t4,"Io / un amico",{via:"down"});
  await nav(ex(g).parti.cp,c1); await nav(ex(g).parti.menu,ex(m).outer); await nav(ex(g).parti.pa,ex(pa).outer); await nav(rSq,ex(sq).outer); await nav(rRe,ex(re).outer); await nav(pIo,t4);
  etichetta(sec,"3.4 e 3.6 scorrono: il foglio è più alto dello schermo.",X(3),Y+1010+20,393);
  nota(sec,X(3),Y2+300,"Camminata e checkpoint",[
   "# Cosa c'è","Schermo acido con timer che non si ferma, punti, banda bendata. Checkpoint (96 pt), Sosta corallo, Passante e Chiudi lontani in basso.","Ogni punto si salva su disco prima del timbro. Timbro inclinato + barra “Annulla” con 5 secondi visibili.","Stati: cerco la posizione (max 10 s), posizione incerta (oltre 50 m: Riprova, dopo 2 tentativi anche “Salva e riprova dopo”), troppo vicino (meno di 200 m: 0 punti), in sospeso (senza GPS: si ritenta al ritorno nell'app).","Menu in un foglio: mi sono perso, nebbia (Pro), squadra, checkpoint modificabili a metà giro, schermo acceso, annulla ultimo punto, regole.",
   "# Regole","Niente mappe, coordinate o direzioni durante il giro (R4). La posizione si legge solo al tap.","Checkpoint +2, sosta +5, 3 punti/km, passante 0, indizio −5, mappa −15. Il punteggio si ricalcola, non si salva.",
   "# Aperto","Automatici: notifiche ripetute da toccare, niente permesso “Sempre” (deciso da Claude, da confermare)."],1000);
  sec.resizeWithoutConstraints(X(6)+393+100, Y2+852+200);
  return {sec, giro:g, chiudi:ex(g).parti.ch, sosta:ex(g).parti.so, menuPerso:m.findOne(x=>x.name==="Riga · Mi sono perso"), menuNebbia:m.findOne(x=>x.name==="Riga · Mappa nella nebbia")};
}
// ---------- 4 · Sosta ----------
function sostaFoglio(sec,name,x,y,{rete=true}={}){
  const f=sheet(sec,name,'crema',{x,y,h:1290,spacing:14});
  const top=row(f,{between:true,name:"testata"}); top.appendChild(O("Sosta n. 2")); top.appendChild(txt("0:47:12",{font:"Black",size:20}));
  const h=row(f,{align:"MAX",name:"titolo"}); const t=T("So-\nsta!",64); h.appendChild(t); t.layoutSizingHorizontal="FILL"; t.textAutoResize="HEIGHT"; h.appendChild(arc('berretto','mezzaluna',{w:110}));
  add(f,O("Dove vi siete fermati?"));
  const cats=["Market","Bar","Pub","Gelato","Forno","Parco","Altro"];
  for (let i=0;i<cats.length;i+=3){ const r=AL("HORIZONTAL",{itemSpacing:8,name:"categorie"}); add(f,r); for (const c of cats.slice(i,i+3)){ const on=c==="Bar"; const p=pill(c,{fill:on?'inchiostro':'bianco',ink:on?'crema':null}); r.appendChild(p); p.layoutSizingHorizontal="FILL"; } if(i+3>=cats.length){ for(let k=cats.length-i;k<3;k++){ const s=box(10,46,"vuoto"); r.appendChild(s); s.layoutSizingHorizontal="FILL"; } } }
  const np=card('senape',{r:28,name:"Nome del posto",op:0.55}); add(f,np);
  if(rete){ add(np,O("Trovato qui vicino"));
    for (const [n,on] of [["Bar Rattazzo",true],["Caffè Nord",false]]){ const r=AL("HORIZONTAL",{name:n,counterAxisAlignItems:"CENTER",paddingTop:13,paddingBottom:13,paddingLeft:18,paddingRight:18}); r.cornerRadius=22; r.fills=[solid(on?'acido':'bianco')]; add(np,r); const t=txt(n,{font:"Bold",size:17}); r.appendChild(t); t.layoutSizingHorizontal="FILL"; if(on) r.appendChild(ico("check",16)); }
    np.appendChild(link("Non è lui")); }
  else add(np,O("Come si chiama?"));
  const cp=K.campo.createInstance(); setT(cp,"Testo","Scrivi il nome…"); add(np,cp);
  if(!rete) add(np,P("Nessuna rete: scrivi il nome. Il posto si riconosce dopo, se è entro 40 m da uno già visto.",{size:15}));
  const vr=row(f,{between:true,name:"voto"}); vr.appendChild(O("Voto · facoltativo")); vr.appendChild(txt("4 su 5",{font:"Bold",size:16}));
  const vv=AL("HORIZONTAL",{name:"cinque cerchi",itemSpacing:0}); add(f,vv);
  for (let i=1;i<=5;i++){ const on=i<=4; const c=fixedAL("HORIZONTAL",54,54,{primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER",name:"voto "+i}); c.cornerRadius=27; c.fills=[solid(on?'senape':'bianco')]; c.strokes=[solid('inchiostro')]; c.strokeWeight=on?3:2; c.strokeAlign="INSIDE"; c.appendChild(txt(String(i),{font:"Black",size:22})); const w=AL("HORIZONTAL",{primaryAxisAlignItems:"CENTER"}); vv.appendChild(w); w.layoutSizingHorizontal="FILL"; w.appendChild(c); }
  add(f,O("Una foto? · facoltativa"));
  const fr=AL("HORIZONTAL",{itemSpacing:8}); add(f,fr); const s1=pill("Scatta",{fill:'lilla'}); fr.appendChild(s1); s1.layoutSizingHorizontal="FILL"; const s2=pill("Dalla galleria",{fill:'bianco'}); fr.appendChild(s2); s2.layoutSizingHorizontal="FILL";
  const ok=add(f,btn("Segna la sosta")); f.appendChild(link("Lascia stare"));
  ex(f).ok=ok; return f;}
async function sezioneSosta(flussi,Y0,G){
  const sec=section("4 · Sosta",0,Y0); flussi.appendChild(sec);
  sectionTitle(sec,"4","Sosta","Tutto in un foglio: categoria, nome del posto (proposte vicine o scritto a mano), voto e foto facoltativi. Niente contatori di birre, niente punti sul consumo. Codice: Walk/SostaSheet.swift");
  const Y=400, X=i=>100+i*553;
  const g=giro(sec,"4.0 Giro in corso",X(0),Y);
  const s=sostaFoglio(sec,"4.1 Sosta",X(1),Y);
  const s2=sostaFoglio(sec,"4.1b Sosta · senza rete",X(2),Y,{rete:false});
  const t=conTimbro(sec,"4.2 Sosta segnata",X(3),Y,"Sosta segnata","Bar · Bar Rattazzo · 4 su 5","corallo","Sosta salvata");
  await arrow(sec,g,ex(s).outer,"Sosta"); await arrow(sec,ex(s2).outer,t,"Segna la sosta"); 
  await arrow(sec,ex(s).outer,t,"Segna la sosta",{via:"under",lift:120});
  etichetta(sec,"Senza rete le proposte vicine non arrivano: si scrive il nome.",X(2),Y+1290+20,393);
  await nav(ex(g).parti.so,ex(s).outer); await nav(ex(s).ok,t); await nav(ex(s2).ok,t);
  nota(sec,X(4),Y,"Sosta",[
   "# Cosa c'è","Un solo foglio crema: categorie fisse + Altro (Market, Bar, Pub, Gelato, Forno, Parco, Altro), proposte dei posti vicini, nome a mano, voto da 1 a 5, foto da fotocamera o galleria.","Il posto si riconosce entro 40 m da uno già visto e finisce nella collezione Posti.","Dopo il salvataggio: timbro corallo con categoria, nome e voto, e Annulla 5 s.",
   "# Regole","La sosta vale +5. Birre e contatori di consumo non esistono (linea guida Apple 1.4.3).","Il punto si scrive su disco prima del timbro (R6).",
   "# Aperto","Sosta a +5 deciso da Claude, da confermare."],700);
  sec.resizeWithoutConstraints(X(4)+700+100, Y+1290+200);
  return {sec};
}

// ---------- 5 · Mi sono perso ----------
function uscita(titolo,sotto,costo,fill){ const r=AL("HORIZONTAL",{name:"Uscita · "+titolo,counterAxisAlignItems:"CENTER",itemSpacing:10,paddingTop:12,paddingBottom:12,paddingLeft:18,paddingRight:12}); r.cornerRadius=26; r.fills=[solid(fill)];
  const tv=AL("VERTICAL",{itemSpacing:2}); r.appendChild(tv); tv.layoutSizingHorizontal="FILL"; tv.appendChild(txt(titolo,{font:"ExtraBold",size:19})); tv.appendChild(txt(sotto,{font:"Medium",size:15}));
  const c=fixedAL("HORIZONTAL",52,52,{primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER",name:"costo"}); c.cornerRadius=26; c.fills=[solid('inchiostro')]; c.appendChild(txt(costo,{font:"Black",size:22,color:'crema'})); r.appendChild(c); return r;}
function mappaSchermo(sec,name,x,y){ const f=figma.createFrame(); sec.appendChild(f); f.name=name; f.resize(393,852); f.x=x; f.y=y; f.cornerRadius=44; f.clipsContent=true; f.fills=[];
  const m=mappaFinta(393,852,{stile:"standard"}); f.appendChild(m); m.x=0; m.y=0;
  const me=circle(26,'blu',{stroke:'bianco',sw:5}); f.appendChild(me); me.x=184; me.y=400; me.name="tu sei qui"; const halo=circle(90,'blu',{op:0.15}); f.appendChild(halo); halo.x=152; halo.y=368;
  const sb=K.status.createInstance(); f.appendChild(sb); sb.x=0; sb.y=0; return f;}
async function sezionePerso(flussi,Y0){
  const sec=section("5 · Mi sono perso, indizio e nebbia",0,Y0); flussi.appendChild(sec);
  sectionTitle(sec,"5","Mi sono perso, indizio e nebbia","Le uscite dal buio, con il costo scritto prima del tap: passante 0, indizio −5 (premium), mappa 30 s −15. “Sono in difficoltà” dà la mappa gratis e lascia il giro aperto. Codice: Walk/PersoFlow.swift, Walk/Indizio.swift");
  const Y=400, Y2=Y+852+260, Y3=Y2+852+260, X=i=>100+i*553;
  // 5.1 scelta
  const a=screen(sec,"5.1 Mi sono perso","rosa",{spacing:12,x:X(0),y:Y});
  topRow(a,"Mi sono perso","Chiudi"); a.appendChild(arc('bombetta','grandi',{w:120,corpo:'senape'})); add(a,T("Chiedi a\nun umano.",48,{align:'CENTER'}));
  const u1=add(a,uscita("Ho chiesto a un passante","Il modo più nobile","0","crema")); const u2=add(a,uscita("Indizio a parole","Al massimo 3 a giro · ne hai usati 0","−5","lilla")); const u3=add(a,uscita("Mappa per 30 secondi","Poi torna il buio","−15","corallo"));
  spacer(a); const dif=add(a,btn("Sono in difficoltà",{stile:'Contorno'}));
  // 5.2 conferma
  const b=screen(sec,"5.2 Vuoi la mappa?","corallo",{spacing:14,x:X(1),y:Y}); spacer(b); b.appendChild(stella("−15","crema",150,-10,44)); add(b,T("Vuoi la\nmappa?",54,{align:'CENTER'})); add(b,P("30 secondi, con la tua posizione. Costa 15 punti. Il timer del giro non si ferma.",{size:18,align:'CENTER'})); spacer(b);
  const bSi=add(b,btn("Sì, mostrami la mappa (−15)",{fs:19,upper:false})); const bNo=b.appendChild(link("No, ce la faccio"));
  // 5.3 tieni premuto
  const c=screen(sec,"5.3 Tieni premuto","inchiostro",{ink:'crema',spacing:10,x:X(2),y:Y}); spacer(c); add(c,T("Tieni premuto",40,{align:'CENTER',color:'crema'})); add(c,P("La mappa resta finché tieni il dito giù. Lasci e si chiude.",{align:'CENTER',color:'crema'})); spacer(c);
  const tp=fixedAL("HORIZONTAL",349,76,{name:"Tieni premuto qui",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); tp.cornerRadius=38; tp.fills=[solid('acido')]; tp.appendChild(txt("Tieni premuto qui",{font:"ExtraBold",size:19})); add(c,tp);
  // 5.4 mappa aperta
  const d=mappaSchermo(sec,"5.4 Mappa per 30 secondi",X(3),Y); { const tq=fixedAL("HORIZONTAL",349,76,{name:"conto alla rovescia",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); tq.cornerRadius=38; tq.fills=[solid('acido')]; tq.appendChild(txt("Lasci e si chiude · 0:24",{font:"ExtraBold",size:19})); d.appendChild(tq); tq.x=22; tq.y=852-20-76-20; }
  // 5.5 mappa chiusa
  const e=screen(sec,"5.5 Mappa chiusa","senape",{grain:true,spacing:14,x:X(4),y:Y}); spacer(e); e.appendChild(stella("−15","corallo",170,8,50)); add(e,T("Mappa\nchiusa",54,{align:'CENTER'})); add(e,P("Il timer non si è mai fermato. Di nuovo alla cieca.",{size:18,align:'CENTER'})); spacer(e); const eOk=add(e,btn("Si riparte"));
  // 5.6 difficoltà
  const h=screen(sec,"5.6 Sono in difficoltà","blu",{ink:'crema',spacing:14,x:X(0),y:Y2});
  { const r=row(h,{gap:10,name:"testata"}); const bk=fixedAL("HORIZONTAL",44,44,{primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); bk.cornerRadius=22; bk.fills=[solid('crema',0.15)]; bk.appendChild(ico("chevron-left",18,'crema')); r.appendChild(bk); r.appendChild(O("Sono in difficoltà",{color:'crema'})); }
  spacer(h); add(h,T("Prima\ntu, poi\nil gioco.",50,{align:'CENTER',color:'crema'})); add(h,P("Mappa senza penalità, finché serve. Il giro resta aperto.",{size:18,align:'CENTER',color:'crema'})); spacer(h);
  const hM=add(h,btn("Mostra la mappa",{fill:'acido',ink:'inchiostro',fs:20,upper:false})); add(h,btn("Prepara la mia posizione",{stile:'Chiaro',fs:20,upper:false})); add(h,btn("Chiama il 112",{fill:'corallo',ink:'inchiostro',fs:20,upper:false})); h.appendChild(link("Sto bene, torno al giro",'crema'));
  const ml=mappaSchermo(sec,"5.7 Mappa libera",X(1),Y2); { const bb=btn("Chiudi la mappa"); ml.appendChild(bb); bb.x=22; bb.y=852-20-68-20; }
  // 5.8 senza rete
  const sr=screen(sec,"5.8 Mappa non disponibile","crema",{grain:true,spacing:14,x:X(2),y:Y2}); spacer(sr); sr.appendChild(arc('cappuccio','tondi',{w:150})); add(sr,T("Mappa non\ndisponibile",44,{align:'CENTER'})); add(sr,P("Nessuna rete. Niente mappa, niente indizio, niente penalità.",{size:18,align:'CENTER'})); spacer(sr); add(sr,btn("Riprova")); add(sr,btn("Chiedi a un passante",{stile:'Contorno'}));
  // indizio
  const i1=screen(sec,"5.9 Indizio · cosa vedete?","lilla",{spacing:14,x:X(0),y:Y3}); topRow(i1,"Indizio a parole · −5","Chiudi"); add(i1,T("Cosa vedete\nintorno?",44)); { const cp=K.campo.createInstance(); setT(cp,"Testo","Una chiesa grande, un tram verde…"); add(i1,cp); } add(i1,P("Facoltativo. Restano 3 indizi in questo giro.",{size:15})); spacer(i1); const iCh=add(i1,btn("Chiedi (−5)"));
  const i2=screen(sec,"5.10 Indizio 1 di 3","lilla",{spacing:14,x:X(1),y:Y3}); topRow(i2,"Indizio 1 di 3","Chiudi"); spacer(i2); i2.appendChild(arc('fascia','grandi',{w:130,corpo:'acido'}));
  { const q=card('crema',{r:28,pad:20,name:"indizio"}); add(i2,q); add(q,txt("“Siete a circa 1,2 km. L'arrivo è alla vostra destra, oltre il parco.”",{font:"ExtraBold",size:26,align:"CENTER"})); }
  spacer(i2); add(i2,btn("Grazie, andiamo")); const i2p=i2.appendChild(link("Più chiaro · indizio 2 (−5)"));
  const i3=screen(sec,"5.11 Indizi finiti","lilla",{spacing:14,x:X(2),y:Y3}); topRow(i3,"Indizio 3 di 3","Chiudi"); spacer(i3); add(i3,T("Indizi\nfiniti",50,{align:'CENTER'})); add(i3,P("Dopo 3 indizi resta la mappa, con il suo malus.",{size:18,align:'CENTER'})); spacer(i3); const i3m=add(i3,btn("Mostrami la mappa (−15)",{fs:19,upper:false}));
  // nebbia
  const nb=figma.createFrame(); sec.appendChild(nb); nb.name="5.12 Mappa nella nebbia (premium)"; nb.resize(393,852); nb.x=X(3); nb.y=Y3; nb.cornerRadius=44; nb.clipsContent=true; nb.fills=[];
  { const m=mappaFinta(393,852,{stile:"imagery"}); nb.appendChild(m); m.x=0; m.y=0;
    const fog=figma.createRectangle(); nb.appendChild(fog); fog.resize(393,852); fog.fills=[solid('inchiostro',0.94)];
    const holes=[[150,330],[205,330],[205,385],[260,385],[260,440]].map(([x,y])=>{const r=figma.createRectangle(); nb.appendChild(r); r.resize(55,55); r.x=x; r.y=y; return r;});
    const sub=figma.subtract([fog,...holes],nb); sub.name="nebbia (quadrati da 50 m scoperti)"; sub.fills=[solid('inchiostro',0.94)];
    const sb=K.status.createInstance(); nb.appendChild(sb); sb.x=0; sb.y=0; recolor(sb,'crema');
    const top=fixedAL("HORIZONTAL",361,50,{name:"testata",primaryAxisAlignItems:"SPACE_BETWEEN",counterAxisAlignItems:"CENTER"}); nb.appendChild(top); top.x=16; top.y=62;
    const o=AL("HORIZONTAL",{paddingLeft:14,paddingRight:14,paddingTop:10,paddingBottom:10}); o.cornerRadius=999; o.fills=[solid('crema')]; o.appendChild(O("Mappa nella nebbia")); top.appendChild(o); top.appendChild(pill("Chiudi",{fill:'acido'})); }
  const nv=screen(sec,"5.13 Tutto nebbia","inchiostro",{ink:'crema',x:X(4),y:Y3}); { const r=row(nv,{between:true}); const o=AL("HORIZONTAL",{paddingLeft:14,paddingRight:14,paddingTop:10,paddingBottom:10}); o.cornerRadius=999; o.fills=[solid('crema')]; o.appendChild(O("Mappa nella nebbia")); r.appendChild(o); r.appendChild(pill("Chiudi",{fill:'acido'})); }
  spacer(nv); add(nv,T("Tutto\nnebbia",50,{align:'CENTER',color:'crema'})); add(nv,P("Segna qualche punto: ogni punto scopre un quadrato di 50 metri.",{size:18,align:'CENTER',color:'crema'})); spacer(nv);
  // frecce
  await arrow(sec,a,b,"Mappa 30 s"); await arrow(sec,b,c,"Sì (−15)"); await arrow(sec,c,d,"Tieni premuto"); await arrow(sec,d,e,"Lasci o 30 s");
  await arrow(sec,a,h,"Sono in difficoltà",{via:"down"}); await arrow(sec,h,ml,"Mostra la mappa"); await arrow(sec,b,sr,"Senza rete",{via:"down"});
  await arrow(sec,h,i1,"",{via:"down",dx1:-150,dx2:-150}); etichetta(sec,"Indizio a parole (da 5.1, premium)",X(0)-90,Y3-150,220);
  await arrow(sec,i1,i2,"Chiedi (−5)"); await arrow(sec,i2,i3,"Dopo il 3°"); await arrow(sec,i3,d,"Mappa (−15)",{via:"up"});
  await nav(u3,b); await nav(u2,i1); await nav(bSi,c); await nav(bNo,a); await nav(tp,d); await nav(dif,h); await nav(hM,ml); await nav(iCh,i2); await nav(i2p,i3); await nav(i3m,c);
  etichetta(sec,"La mappa è finta: nel telefono è Apple Maps con la tua posizione.",X(3),Y+852+20,393);
  etichetta(sec,"Dal menu (premium). Mappa satellitare, solo trascinamento, zoom bloccato; ogni punto segnato scopre un quadrato da 50 m.",X(3),Y3+852+20,393);
  nota(sec,X(3),Y2,"Mi sono perso",[
   "# Cosa c'è","Tre uscite con il costo in un bollino nero: passante 0, indizio −5 (premium, max 3), mappa 30 s −15.","Mappa 30 s: conferma, poi “tieni premuto”; lasci e si chiude. Il timer del giro non si ferma mai.","Sono in difficoltà: mappa senza penalità, condividi la posizione, chiama il 112. Il giro resta aperto.","Senza rete: niente mappa, niente indizio, niente penalità.","Indizi a regole (distanza, direzione relativa, un posto vicino all'arrivo), senza AI. Dopo 3 indizi resta la mappa.","Nebbia: eccezione voluta a R4, non serve a orientarsi.",
   "# Aperto","Indizio senza AI e penalità fissa della mappa: decisi da Claude il 13/12, da confermare."],900);
  sec.resizeWithoutConstraints(X(4)+393+100, Y3+852+260);
  return {sec, scelta:a};
}
// ---------- 6 · Chiusura e rivelazione ----------
function marker(lettera,fill,{d=40,ink='inchiostro'}={}){ const m=fixedAL("HORIZONTAL",d,d,{name:"Segnaposto · "+lettera,primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); m.cornerRadius=d/2; m.fills=[solid(fill)]; m.strokes=[solid('inchiostro')]; m.strokeWeight=3; m.appendChild(txt(lettera,{font:"Black",size:Math.round(d*0.42),color:ink})); return m;}
function cartaGiro(arcano){
  const c=AL("VERTICAL",{name:"Carta del giro · "+arcano.nome,itemSpacing:10,paddingTop:16,paddingBottom:16,paddingLeft:16,paddingRight:16,counterAxisAlignItems:"CENTER"});
  c.cornerRadius=34; c.fills=[solid('crema')]; c.strokes=[solid(arcano.sfondo)]; c.strokeWeight=8; c.strokeAlign="OUTSIDE"; c.resize(320,100); c.counterAxisSizingMode="FIXED"; c.primaryAxisSizingMode="AUTO";
  const top=AL("HORIZONTAL",{name:"numero e data"}); add(c,top); top.primaryAxisAlignItems="SPACE_BETWEEN"; top.appendChild(O(arcano.numero)); top.appendChild(O("sab 13 dic"));
  const fig=fixedAL("HORIZONTAL",288,260,{name:"figura",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); fig.cornerRadius=26; fig.fills=[solid(arcano.sfondo),{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}]; add(c,fig);
  fig.appendChild(arc(arcano.cap,arcano.occhi,{w:210,corpo:arcano.corpo}));
  add(c,T(arcano.nome,34,{align:'CENTER'})); c.appendChild(txt("Giro di sabato",{font:"Bold",size:18})); c.appendChild(txt("6,4 km · 2 soste · 28 punti",{font:"ExtraBold",size:15,upper:true,ls:6}));
  return c;}
async function sezioneChiusura(flussi,Y0,G){
  const sec=section("6 · Chiusura e rivelazione",0,Y0); flussi.appendChild(sec);
  sectionTitle(sec,"6","Chiusura e rivelazione","Si chiude tenendo premuto. Poi si scopre tutto: la mappa del giro contro la strada più corta, il riepilogo dei punti, la carta del giro da mandare al gruppo, la premiazione. Codice: Walk/ChiusuraFlow.swift, Rivela/RivelaView.swift, Rivela/Carta.swift");
  const Y=400, Y2=Y+852+260, X=i=>100+i*553;
  const g0=giro(sec,"6.0 Giro in corso",X(0),Y,{punti:28,segnati:11,ora:"1:52:04"});
  // 6.1 tieni premuto
  const a=giro(sec,"6.1 Chiudere il giro?",X(1),Y,{punti:28,segnati:11,ora:"1:52:04"}); dim(a);
  { const c=cartaCentrale(a,{top:230}); add(c,T("Chiudere\nil giro?",44,{align:'CENTER'})); add(c,P("Tieni premuto 3 secondi. Lasci e non succede niente.",{align:'CENTER'}));
    const bar=fixedAL("HORIZONTAL",301,76,{name:"Tieni premuto (a metà)",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); bar.cornerRadius=38; bar.fills=[]; bar.strokes=[solid('inchiostro')]; bar.strokeWeight=3; bar.strokeAlign="INSIDE"; bar.clipsContent=true; add(c,bar);
    const pr=rect(170,76,'corallo'); pr.name="avanzamento"; at(bar,pr,0,0); bar.appendChild(txt("Tieni…",{font:"ExtraBold",size:22,upper:true}));
    c.appendChild(link("Continua a camminare")); }
  // 6.2 attesa
  const att=(name,x,y,online)=>{ const f=screen(sec,name,'blu',{ink:'crema',spacing:16,x,y}); spacer(f); f.appendChild(stella("Fine!",'acido',200,-8,52)); add(f,T("Ecco dove\nsiete stati",50,{align:'CENTER',color:'crema'}));
    add(f,P(online?"Il vostro giro e quello più corto, uno sopra l'altro.":"Niente rete: punti e statistiche subito. Il percorso a piedi lo calcoliamo quando torna.",{size:18,align:'CENTER',color:'crema'})); spacer(f);
    const b=add(f,btn("Rivela",{fill:'acido',ink:'inchiostro',h:80,fs:30})); let l=null; if(!online){ l=link("Vedi il riepilogo",'crema'); f.appendChild(l);} ex(f).rivela=b; ex(f).vedi=l; return f; };
  const b=att("6.2 Ecco dove siete stati",X(2),Y,true);
  const b2=att("6.2b Senza rete",X(2),Y2,false);
  // 6.3 mappa del giro
  const mp=mappaSchermo(sec,"6.3 Mappa del giro",X(3),Y);
  { const m=mappaFinta(393,852,{stile:"muted"}); mp.insertChild(0,m);
    const giroPts=[[70,640],[95,560],[150,520],[140,440],[205,400],[260,430],[300,360],[250,300],[300,240],[330,190]];
    polyline(mp,giroPts,{color:'inchiostro',w:13}); polyline(mp,giroPts,{color:'corallo',w:7});
    polyline(mp,[[70,640],[200,420],[330,190]],{color:'blu',w:6,dash:[14,10]});
    for (const [l,f,x,y] of [["P",'acido',50,620],["A",'corallo',310,170]]) at(mp,marker(l,f),x,y);
    const so=marker("",'senape',{d:34}); so.name="Sosta"; so.appendChild(ico("tazza",16)); so.children[0].remove(); at(mp,so,123,423);
    at(mp,marker("?",'lilla',{d:34}),233,283);
    const pe=AL("HORIZONTAL",{name:"PERSI",paddingTop:4,paddingBottom:4,paddingLeft:10,paddingRight:10}); pe.cornerRadius=999; pe.fills=[solid('rosa')]; pe.strokes=[solid('inchiostro')]; pe.strokeWeight=3; pe.appendChild(txt("PERSI",{font:"Black",size:14})); at(mp,pe,270,345);
    const tab=AL("HORIZONTAL",{name:"tabellone",itemSpacing:10,counterAxisAlignItems:"CENTER"}); at(mp,tab,22,66);
    const p1=AL("VERTICAL",{name:"punti",paddingTop:8,paddingBottom:8,paddingLeft:16,paddingRight:16}); p1.cornerRadius=22; p1.fills=[solid('acido')]; p1.strokes=[solid('inchiostro')]; p1.strokeWeight=3; p1.appendChild(txt("28",{font:"Black",size:34})); p1.appendChild(txt("punti",{font:"Bold",size:13})); tab.appendChild(p1); p1.rotation=3;
    const p2=AL("VERTICAL",{name:"km e tempo",itemSpacing:2,paddingTop:8,paddingBottom:8,paddingLeft:14,paddingRight:14}); p2.cornerRadius=22; p2.fills=[solid('crema')]; p2.strokes=[solid('inchiostro')]; p2.strokeWeight=3; p2.appendChild(txt("6,4 km",{font:"Black",size:20})); p2.appendChild(txt("1h 52'",{font:"Bold",size:15})); tab.appendChild(p2);
    const lg=AL("VERTICAL",{name:"legenda",itemSpacing:8,paddingTop:10,paddingBottom:10,paddingLeft:16,paddingRight:16}); lg.cornerRadius=22; lg.fills=[solid('crema')]; lg.strokes=[solid('inchiostro')]; lg.strokeWeight=3; at(mp,lg,22,852-42-68-12-96); lg.resize(349,96); lg.counterAxisSizingMode="FIXED";
    const lr=AL("HORIZONTAL",{itemSpacing:14,counterAxisAlignItems:"CENTER"}); lg.appendChild(lr);
    const leg=(col,t,dash)=>{const h=AL("HORIZONTAL",{itemSpacing:6,counterAxisAlignItems:"CENTER"}); const s=box(26,8,"segno"); polyline(s,[[2,4],[24,4]],{color:col,w:6,dash:dash?[6,5]:null}); h.appendChild(s); h.appendChild(txt(t,{font:"Bold",size:14})); return h;};
    lr.appendChild(leg('corallo',"Il vostro giro")); lr.appendChild(leg('blu',"Il più corto",true));
    lg.appendChild(txt("+2,1 km rispetto alla strada più corta",{font:"Bold",size:14}));
    const rb=btn("Riepilogo"); at(mp,rb,22,852-42-68); ex(mp).riep=rb;
    const hi=K.home.createInstance(); at(mp,hi,0,818); }
  // 6.4 riepilogo
  const r=screen(sec,"6.4 Riepilogo",'acido',{spacing:14,x:X(4),y:Y,h:1290,top:62});
  topRow(r,"Giro di sabato","Fine"); add(r,T("28 punti",64,{align:'CENTER'}));
  add(r,txt("6,4 km · 1h 52'",{font:"Bold",size:19,align:'CENTER'})); add(r,P("7 checkpoint · 2 soste · 1 mappa",{align:'CENTER'}));
  { const c=card('crema',{r:26,gap:0,name:"righe punti"}); c.paddingLeft=c.paddingRight=18; c.paddingTop=c.paddingBottom=6; add(r,c);
    for (const [v,q,p] of [["Checkpoint","7","+14"],["Soste","2","+10"],["Km a piedi","6,4 km","+19"],["Passante","1","0"],["Mappa 30 s","1","−15"]]){ const rr=AL("HORIZONTAL",{name:v,itemSpacing:10,paddingTop:12,paddingBottom:12,counterAxisAlignItems:"CENTER"}); add(c,rr); rr.strokes=[solid('inchiostro',0.12)]; rr.strokeWeight=0; rr.strokeBottomWeight=1; const tv=txt(v,{font:"Bold",size:17}); rr.appendChild(tv); tv.layoutSizingHorizontal="FILL"; rr.appendChild(txt(q,{font:"Medium",size:16})); const tp=txt(p,{font:"Black",size:18,align:'RIGHT'}); rr.appendChild(tp); tp.textAutoResize="HEIGHT"; tp.resize(52,tp.height); } }
  add(r,P("Avete fatto 2,1 km in più della strada più corta. Ben fatto: era il punto.",{size:16,align:'CENTER'}));
  const bCarta=add(r,btn("La vostra carta",{fill:'corallo',ink:'inchiostro'})); const bGuarda=add(r,btn("Guarda il percorso")); const bPrem=add(r,btn("Premiazione",{fill:'lilla',ink:'inchiostro',fs:20}));
  add(r,P("Senza premium: “Premiazione · Pro” spento, e sotto “Badge, statistiche e premiazione sono premium.”",{size:15,align:'CENTER'}));
  // 6.5 carta
  const cs=sheet(sec,"6.5 La vostra carta",'senape',{x:X(5),y:Y,h:1010,spacing:16});
  topRow(cs,"La vostra carta","Chiudi");
  { const w=box(349,480,"carta (inclinata −3°)"); add(cs,w,false); const cc=cartaGiro({numero:"III",nome:"La Corridora",sfondo:'corallo',cap:'fascia',occhi:'grandi',corpo:'acido'}); at(w,cc,14,10); cc.rotation=3; }
  add(cs,P("È uscito La Corridora. Pescata a caso, ma resta quella di questo giro.",{size:16,align:'CENTER'}));
  add(cs,btn("Condividi la carta"));
  // 6.6 premiazione
  const pz=sheet(sec,"6.6 Premiazione",'lilla',{x:X(6),y:Y,spacing:14});
  topRow(pz,"Premiazione","Chiudi"); add(pz,T("Tocca a\nGiulia",50)); add(pz,P("Il momento migliore del giro?",{size:18}));
  for (const [t,on] of [["Bar Sport · 15:10",false],["Marco chiede la strada · 15:42",true],["La mappa della vergogna · 16:05",false],["Il Forno di Pino · 16:30",false]]){ const o=AL("HORIZONTAL",{name:t,paddingTop:16,paddingBottom:16,paddingLeft:16,paddingRight:16,counterAxisAlignItems:"CENTER"}); o.cornerRadius=22; o.fills=[solid(on?'acido':'crema')]; add(pz,o); const tt=txt(t,{font:"Bold",size:17}); o.appendChild(tt); tt.layoutSizingHorizontal="FILL"; if(on) o.appendChild(ico("check",16)); }
  spacer(pz); const passa=add(pz,btn("Passa a Marco",{fs:19,upper:false}));
  // 6.7 vince
  const vi=sheet(sec,"6.7 Vince",'lilla',{x:X(6),y:Y2,spacing:16});
  topRow(vi,"Premiazione","Chiudi"); spacer(vi); vi.appendChild(stella("Vince",'acido',150,-10,36)); add(vi,T("Marco chiede\nla strada · 15:42",36,{align:'CENTER'})); add(vi,P("2 voti su 3.",{size:18,align:'CENTER'})); spacer(vi); add(vi,btn("Fatto"));
  // frecce e link
  await arrow(sec,g0,a,"Chiudi"); await arrow(sec,a,b,"3 s premuto"); await arrow(sec,b,mp,"Rivela"); await arrow(sec,mp,r,"Riepilogo");
  await arrow(sec,r,ex(cs).outer,"La vostra carta"); await arrow(sec,ex(cs).outer,ex(pz).outer,"Premiazione",{via:"over",lift:70}); await arrow(sec,ex(pz).outer,ex(vi).outer,"Ultimo voto",{via:"down"});
  await arrow(sec,b,b2,"Senza rete",{via:"down"}); await arrow(sec,b2,r,"Vedi il riepilogo",{via:"under",lift:80});
  await nav(ex(g0).parti.ch,a); await nav(a.findOne(x=>x.name==="Tieni premuto (a metà)"),b); await nav(ex(b).rivela,mp); await nav(ex(b2).vedi,r); await nav(ex(b2).rivela,mp); await nav(ex(mp).riep,r);
  await nav(bCarta,ex(cs).outer); await nav(bGuarda,mp); await nav(bPrem,ex(pz).outer); await nav(passa,ex(vi).outer);
  etichetta(sec,"6.4 scorre: alto 1290.",X(4),Y+1290+20);
  nota(sec,X(0),Y2,"Chiusura e rivelazione",[
   "# Cosa c'è","Chiudere: tieni premuto 3 s, lasci e non succede niente. Il punto d'arrivo si salva su disco prima della rivelazione.","Rivela: prima volta in cui si vede una mappa. Il vostro giro in corallo con bordo nero, la strada più corta in blu tratteggiata. Segnaposto partenza, arrivo, soste, indizi e “PERSI” dove si è guardata la mappa.","Riepilogo: le righe a 0 si nascondono. Il punteggio si ricalcola sempre.","Carta del giro: arcano pescato a caso ma fisso per quel giro (8 arcani). Si gira con una molla e si condivide come immagine.","Premiazione (premium): si passa il telefono, ognuno vota il momento migliore.",
   "# Regole","Birre: mai nei punti. Senza rete i km sono in linea d'aria finché il percorso non si calcola.",
   "# Aperto","Mappa: qui è finta, in app è Apple Maps (MapKit) “muted”."],1000);
  sec.resizeWithoutConstraints(X(6)+393+100, Y2+852+200);
  return {sec, primo:a};
}
// ---------- 7 · Collezioni, archivio, profilo, premium ----------
function tocco(root,label){ const t=root.findOne(n=>n.type==="TEXT"&&n.characters.trim().toLowerCase()===label.toLowerCase()); if(!t) return null; let n=t; while(n.parent&&n.parent!==root&&n.type!=="INSTANCE") n=n.parent; return n; }
function barretta(w,val){ const b=box(w,8,"barretta"); at(b,rect(w,8,'inchiostro',{r:4,op:0.12}),0,0); at(b,rect(Math.max(8,w*val),8,'corallo',{r:4}),0,0); return b; }
function dorso(w,h,r){ const d=fixedAL("HORIZONTAL",w,h,{name:"dorso",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); d.cornerRadius=r; d.fills=[solid('inchiostro')]; d.clipsContent=true; const s=figma.createStar(); s.pointCount=12; s.innerRadius=0.55; s.resize(w*0.75,w*0.75); s.fills=[solid('crema',0.12)]; at(d,s,w*0.125,(h-w*0.75)/2); d.appendChild(txt("?",{font:"Black",size:56,color:'crema'})); return d; }
const TAROCCHI=[["0","Il Viandante",'senape','berretto','benda','senape'],["I","L'Oste",'acido','bombetta','tondi','corallo'],["II","Il Passante",'lilla','cappuccio','tondi','acido'],["III","La Corridora",'corallo','fascia','grandi','acido']];
function cartaMini(t,preso,{prog=0.3,cont="3/10 km"}={}){
  const c=AL("VERTICAL",{name:"Carta · "+(preso?t[1]:t[0]+" coperta"),itemSpacing:6,paddingTop:10,paddingBottom:10,paddingLeft:10,paddingRight:10,counterAxisAlignItems:"CENTER"}); c.cornerRadius=26; c.fills=[solid('crema')]; if(preso){c.strokes=[solid(t[2])]; c.strokeWeight=4; c.strokeAlign="INSIDE";}
  c.resize(168,100); c.counterAxisSizingMode="FIXED"; c.primaryAxisSizingMode="AUTO";
  if(preso){ const f=fixedAL("HORIZONTAL",148,150,{name:"fronte",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); f.cornerRadius=20; f.fills=[solid(t[2])]; f.appendChild(arc(t[3],t[4],{w:118,corpo:t[5]})); c.appendChild(f); }
  else c.appendChild(dorso(148,150,20));
  c.appendChild(txt(t[0],{font:"Black",size:14})); c.appendChild(txt(preso?t[1]:"???",{font:"ExtraBold",size:16}));
  if(!preso){ c.appendChild(barretta(148,prog)); c.appendChild(txt(cont,{font:"Medium",size:13})); }
  if(preso) c.rotation=(t[0].length%2===0?-2:2); return c; }
function fotoFinta(w,h,col,r=18,name="foto (finta)"){ const f=figma.createFrame(); f.name=name; f.resize(w,h); f.cornerRadius=r; f.clipsContent=true; f.fills=[{type:'SOLID',color:rgb(col)},{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}];
  const a=figma.createEllipse(); a.resize(w*0.7,w*0.7); a.fills=[{type:'SOLID',color:{r:1,g:1,b:1},opacity:0.18}]; at(f,a,w*0.45,h*0.5); const b=figma.createRectangle(); b.resize(w*0.5,h*0.35); b.cornerRadius=8; b.fills=[{type:'SOLID',color:{r:0,g:0,b:0},opacity:0.12}]; at(f,b,w*0.08,h*0.15); return f; }
function rigaPosto(nome,sotto,{fill='crema',azione}={}){ const r=AL("HORIZONTAL",{name:"Posto · "+nome,itemSpacing:10,paddingTop:14,paddingBottom:14,paddingLeft:18,paddingRight:14,counterAxisAlignItems:"CENTER"}); r.cornerRadius=22; r.fills=[solid(fill)]; const v=AL("VERTICAL",{itemSpacing:2}); r.appendChild(v); v.layoutSizingHorizontal="FILL"; v.appendChild(txt(nome,{font:"ExtraBold",size:18})); v.appendChild(txt(sotto,{font:"Medium",size:15})); if(azione) r.appendChild(link(azione)); return r; }
function postiSchermo(sec,name,x,y,aperto){
  const s=sheet(sec,name,'senape',{x,y,h:aperto?960:1120,spacing:12});
  topRow(s,"I posti","Chiudi"); add(s,T("Dove vi\nsiete fermati",46));
  if(aperto){ const c=card('crema',{r:22,name:"giro aperto"}); add(s,c); add(c,P("C'è un giro aperto: la mappa dei posti torna quando lo chiudi.",{size:16})); }
  else { const m=mappaFinta(349,300); m.cornerRadius=26; add(s,m,false); for (const [n,x2,y2,f] of [["3",80,90,'corallo'],["1",200,60,'acido'],["2",250,190,'corallo'],["1",120,210,'lilla']]){ const mk=marker(n,f,{d:34}); at(m,mk,x2,y2);} }
  add(s,O("Da provare")); { const r=AL("HORIZONTAL",{itemSpacing:8,counterAxisAlignItems:"CENTER"}); add(s,r); const cp=K.campo.createInstance(); setT(cp,"Testo","Nome di un bar o un forno"); r.appendChild(cp); cp.layoutSizingHorizontal="FILL"; r.appendChild(pill("Aggiungi",{fill:'inchiostro',ink:'crema'})); }
  add(s,rigaPosto("Forno Brisa","Da provare · via Galliera",{azione:"Togli"}));
  add(s,O("Visti")); add(s,rigaPosto("Bar Sport","3 soste · ultima sab 13 dic")); add(s,rigaPosto("Il Forno di Pino","1 sosta · sab 13 dic")); add(s,rigaPosto("Bagno Sala Borsa","Bagno gratis · 1 volta",{fill:'bianco'}));
  return s; }
async function sezioneHome(flussi,Y0){
  const sec=section("7 · Collezioni, archivio, profilo e premium",0,Y0); flussi.appendChild(sec);
  sectionTitle(sec,"7","Collezioni, archivio, profilo e premium","Tutto quello che parte dalla Home fuori dal giro: i 22 tarocchi da sbloccare, i posti (bangla e bagni), le foto delle soste col bollo, l'archivio dei giri, il premium e il profilo. Codice: Avvio/HomeView.swift, Avvio/Tarocchi.swift, Avvio/ArchivioPosti.swift, Avvio/FotoGalleria.swift, Avvio/PremiumSheet.swift");
  const Y=440, Y2=Y+1300, Y3=Y2+852+200, X=i=>100+i*553;
  let h0=null; const src=await figma.getNodeByIdAsync("10:262");
  if(src){ h0=src.clone(); sec.appendChild(h0); h0.x=X(0); h0.y=Y; h0.name="7.0 Home (con giri chiusi)"; }
  else { h0=screen(sec,"7.0 Home",'crema',{grain:true,x:X(0),y:Y}); add(h0,T("Senza\nMappa",60)); }
  // 7.1 tarocchi
  const ta=sheet(sec,"7.1 Tarocchi",'crema',{grain:true,x:X(1),y:Y,h:1240,spacing:14});
  topRow(ta,"Tarocchi","Chiudi"); add(ta,T("Il vostro\nmazzo",50)); add(ta,P("4 su 22. Ogni carta ha il suo traguardo: camminate e si girano."));
  const gr=AL("VERTICAL",{name:"griglia",itemSpacing:14}); add(ta,gr); let primo=null;
  const carte=[cartaMini(TAROCCHI[0],true),cartaMini(TAROCCHI[1],true),cartaMini(TAROCCHI[2],true),cartaMini(TAROCCHI[3],true),cartaMini(["IV"],false,{prog:0.66,cont:"2/3 giri puliti"}),cartaMini(["V"],false,{prog:0,cont:"0/1"})];
  for (let i=0;i<carte.length;i+=2){ const r=AL("HORIZONTAL",{itemSpacing:12}); add(gr,r); r.appendChild(carte[i]); r.appendChild(carte[i+1]); } primo=carte[0];
  // 7.2 dettaglio
  const det=(name,x,y,preso)=>{ const s=sheet(sec,name,'crema',{x,y,spacing:16}); topRow(s,preso?"0":"IV","Chiudi");
    const w=box(349,332,"carta grande"); add(s,w,false); let f;
    if(preso){ f=fixedAL("HORIZONTAL",337,320,{name:"fronte",primaryAxisAlignItems:"CENTER",counterAxisAlignItems:"CENTER"}); f.cornerRadius=30; f.fills=[solid('senape'),{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}]; f.appendChild(arc('berretto','benda',{w:230,corpo:'senape'})); }
    else f=dorso(337,320,30);
    f.strokes=[solid('bianco')]; f.strokeWeight=6; f.strokeAlign="OUTSIDE"; at(w,f,6,6); f.rotation=2;
    add(s,T(preso?"Il Viandante":"Carta coperta",40,{align:'CENTER'})); add(s,txt(preso?"Chiudi il primo giro.":"Chiudi un giro senza mappa né indizi (almeno 3 checkpoint).",{font:"Bold",size:18,align:'CENTER',lh:130}));
    if(preso) s.appendChild(adesivo("Presa",'acido')); else { const bb=barretta(289,0.66); s.appendChild(bb); s.appendChild(txt("2/3",{font:"Bold",size:17})); } return s; };
  const d1=det("7.2 Carta presa",X(1),Y2,true); const d2=det("7.2b Carta coperta",X(1),Y3,false);
  // 7.3 posti
  const po=postiSchermo(sec,"7.3 I posti",X(2),Y,false); const po2=postiSchermo(sec,"7.3b I posti con un giro aperto",X(2),Y2,true);
  // 7.4 foto
  const fo=sheet(sec,"7.4 Foto",'crema',{grain:true,x:X(3),y:Y,spacing:14});
  topRow(fo,"Foto","Chiudi"); add(fo,T("Le vostre\nsoste",50)); add(fo,P("7 foto. Tocca per condividerla."));
  const fg=AL("VERTICAL",{name:"griglia foto",itemSpacing:8}); add(fo,fg); const cols=["C58B5A","7C9A6B","D9A441","8E6F9E","B5654A","5F7F96","A98F6C"]; let f1=null;
  for (let i=0;i<3;i++){ const r=AL("HORIZONTAL",{itemSpacing:8}); fg.appendChild(r); for (let j=0;j<3;j++){ const k=i*3+j; if(k>=cols.length) break; const ph=fotoFinta(111,111,cols[k]); ph.strokes=[solid('inchiostro')]; ph.strokeWeight=2; ph.strokeAlign="INSIDE"; r.appendChild(ph); if(!f1) f1=ph; } }
  // 7.5 foto dettaglio
  const fd=sheet(sec,"7.5 Foto col bollo",'crema',{x:X(3),y:Y2,spacing:14});
  topRow(fd,"Bar Sport","Chiudi");
  { const ph=fotoFinta(349,520,"C58B5A",24,"foto con bollo"); add(fd,ph,false);
    const v=arc('berretto','benda',{w:96,corpo:'senape',rot:8}); at(ph,v,236,18);
    const sm=AL("HORIZONTAL",{name:"bollo SENZA MAPPA",paddingTop:8,paddingBottom:8,paddingLeft:16,paddingRight:16}); sm.cornerRadius=999; sm.fills=[solid('acido')]; sm.strokes=[solid('bianco')]; sm.strokeWeight=5; sm.strokeAlign="OUTSIDE"; sm.appendChild(txt("SENZA MAPPA",{font:"Black",size:26})); at(ph,sm,22,410); sm.rotation=5;
    const dt=AL("HORIZONTAL",{name:"posto e data",paddingTop:5,paddingBottom:5,paddingLeft:11,paddingRight:11}); dt.cornerRadius=999; dt.fills=[solid('inchiostro')]; dt.appendChild(txt("Bar Sport · 13 dic 2026",{font:"Bold",size:15,color:'crema'})); at(ph,dt,22,472); }
  add(fd,btn("Condividi")); add(fd,P("Instagram, WhatsApp, dove vuoi. Il bollo resta sulla foto.",{size:15,align:'CENTER'}));
  // 7.6 archivio
  const ar=sheet(sec,"7.6 Archivio",'lilla',{x:X(4),y:Y,spacing:12});
  topRow(ar,"Archivio","Chiudi"); add(ar,T("I vostri\ngiri",50));
  for (const [n,p,s] of [["Giro di sabato","28 punti","sab 13 dic · 6,4 km · 2 soste"],["Bolognina by night","19 punti","ven 5 dic · 4,1 km · 3 soste"],["Primo giro","11 punti","dom 30 nov · 2,2 km · 1 sosta"]]){ const c=card('crema',{r:24,gap:4,name:"Giro · "+n}); add(ar,c); const r=AL("HORIZONTAL",{itemSpacing:8}); add(c,r); const t=txt(n,{font:"ExtraBold",size:19}); r.appendChild(t); t.layoutSizingHorizontal="FILL"; r.appendChild(txt(p,{font:"Black",size:18})); add(c,txt(s,{font:"Medium",size:15})); }
  { const t=P("Tieni premuto un giro per cancellarlo.",{size:14}); t.opacity=0.7; add(ar,t); }
  // 7.7 premium
  const pr=sheet(sec,"7.7 Premium",'rosa',{x:X(5),y:Y,h:1180,spacing:14});
  topRow(pr,"Premium","Chiudi"); pr.appendChild(stella("Pro",'acido',110,-12,26)); add(pr,T("Più gente,\nmeno fatica",46,{align:'CENTER'}));
  add(pr,P("Il gioco è tutto gratis. Il premium aggiunge squadre grandi, automatici, nebbia e premiazione.",{align:'CENTER'}));
  { const c=card('crema',{r:26,gap:0,name:"tabella"}); add(pr,c);
    const riga3=(a,b,cc,head)=>{ const r=AL("HORIZONTAL",{itemSpacing:8,paddingTop:10,paddingBottom:10}); add(c,r); r.strokes=[solid('inchiostro',0.12)]; r.strokeWeight=0; r.strokeBottomWeight=head?0:1; const t1=txt(a,{font:"ExtraBold",size:15}); r.appendChild(t1); t1.textAutoResize="HEIGHT"; t1.resize(92,t1.height); for (const s of [b,cc]){ const t=txt(s,{font:head?"Black":"Medium",size:head?15:14,lh:125}); r.appendChild(t); t.layoutSizingHorizontal="FILL"; t.textAutoResize="HEIGHT"; } };
    riga3("","Free","Premium",true);
    for (const [a,b,cc] of [["Avvio","Solo io o fino a 3 amici","Squadre da 4 in su"],["Checkpoint","A mano, promemoria","Automatici via notifica"],["Durante","Sosta, passante, mi sono perso","Nebbia, indizio a parole"],["Chiusura","Punteggio, percorso, carta","Premiazione, badge, statistiche"],["Dopo","Archivio dei tuoi giri","Nebbia totale, sfide tra squadre"]]) riga3(a,b,cc); }
  add(pr,btn("Abbonati · presto",{fill:'verde',ink:'crema',op:0.55})); add(pr,P("Prezzo e prova gratis si decidono più avanti.",{size:15,align:'CENTER'}));
  { const c=card('crema',{r:24,dir:"HORIZONTAL",name:"Prova premium"}); c.counterAxisAlignItems="CENTER"; add(pr,c); const v=AL("VERTICAL",{itemSpacing:2}); c.appendChild(v); v.layoutSizingHorizontal="FILL"; v.appendChild(txt("Prova premium",{font:"ExtraBold",size:18})); const s2=txt("Solo per i test: sblocca tutto su questo telefono.",{font:"Medium",size:15}); v.appendChild(s2); s2.textAutoResize="HEIGHT"; s2.layoutSizingHorizontal="FILL";
    const sw=fixedAL("HORIZONTAL",51,31,{name:"interruttore (acceso)",paddingLeft:2,paddingRight:2,counterAxisAlignItems:"CENTER",primaryAxisAlignItems:"MAX"}); sw.cornerRadius=16; sw.fills=[solid('verde')]; sw.appendChild(circle(27,'bianco')); c.appendChild(sw); }
  // 7.8 profilo
  const pf=sheet(sec,"7.8 Profilo",'crema',{grain:true,x:X(6),y:Y,spacing:16});
  add(pf,O("Profilo",{align:'CENTER'})); pf.appendChild(arc('cappuccio','tondi',{w:130})); add(pf,T("Ciao,\nviandante",44,{align:'CENTER'})); add(pf,P("Accesso con Apple (di prova, solo su questo telefono).",{align:'CENTER'}));
  spacer(pf); add(pf,btn("Esci e rifai l'onboarding",{stile:'Contorno',fs:18,upper:false})); add(pf,btn("Chiudi"));
  // frecce dalla Home e link
  const dest=[["Tarocchi",ex(ta).outer],["Posti",ex(po).outer],["Foto",ex(fo).outer],["Archivio",ex(ar).outer],["Premium",ex(pr).outer]];
  let i=0; for (const [l,d] of dest){ await arrow(sec,h0,d,l,{via:"over",lift:40+i*45,dx1:-150+i*60}); await nav(tocco(h0,l),d); i++; }
  await arrow(sec,h0,ex(pf).outer,"Profilo",{via:"over",lift:40+5*45,dx1:160});
  { const pers=h0.findOne(n=>n.type==="INSTANCE"&&/persona|profilo/i.test(n.name)); await nav(pers,ex(pf).outer); }
  await arrow(sec,ex(ta).outer,ex(d1).outer,"Carta presa",{via:"down"}); await arrow(sec,ex(d1).outer,ex(d2).outer,"Carta coperta",{via:"down"});
  await arrow(sec,ex(po).outer,ex(po2).outer,"Con un giro aperto",{via:"down"}); await arrow(sec,ex(fo).outer,ex(fd).outer,"Tocca una foto",{via:"down"});
  await nav(primo,ex(d1).outer); await nav(carte[4],ex(d2).outer); await nav(f1,ex(fd).outer);
  etichetta(sec,"7.1, 7.3 e 7.7 scorrono.",X(4),Y+852+30);
  nota(sec,X(4),Y2,"Collezioni, archivio, profilo e premium",[
   "# Cosa c'è","Home: tre tessere (Tarocchi, Posti, Foto) e due pillole (Archivio, Premium). Il cerchio in alto apre il profilo.","Tarocchi: 22 carte, ognuna con un traguardo. Si ricalcolano dai giri come il punteggio, niente da salvare. Coperte: dorso nero col punto di domanda, barra e conteggio.","Posti: mappa dei bangla e dei bagni visti, “da provare” aggiunti a mano (si cercano con Apple Maps). Con un giro aperto la mappa sparisce (R4).","Foto: le foto delle soste; condivise con il bollo SENZA MAPPA, posto, data e il Viandante bendato.","Archivio: giri chiusi, si cancellano con un tocco lungo e conferma.","Premium: tabella Free/Premium, abbonamento ancora spento, interruttore “Prova premium” solo per i test.",
   "# Aperto","Prezzo e prova gratis del premium. Foto e mappe qui sono finte."],1000);
  sec.resizeWithoutConstraints(X(6)+393+100, Y3+852+200);
  return {sec, home:h0};
}
// ---------- pagina "Mappa e handoff" ----------
async function paginaMappa(pag,flussi){
  for (const n of pag.children.filter(x=>x.name==="Mappa dei flussi"||x.name==="Regole e domande aperte")) n.remove();
  const conta=pre=>{ const s=flussi.children.find(x=>x.type==="SECTION"&&x.name.startsWith(pre+" · ")); return s? s.children.filter(c=>c.type==="FRAME"&&/^\d+\.\d/.test(c.name)).length : 0; };
  const W=AL("VERTICAL",{name:"Mappa dei flussi",itemSpacing:40,paddingTop:80,paddingBottom:80,paddingLeft:80,paddingRight:80}); pag.appendChild(W); W.x=0; W.y=0; W.cornerRadius=48; W.fills=[solid('crema'),{type:'IMAGE',imageHash:GRAIN,scaleMode:'TILE',scalingFactor:0.5}];
  W.appendChild(T("Mappa dei flussi",96)); W.appendChild(P("Senza Mappa v2 (SwiftUI). Ogni riquadro è una sezione della pagina Flussi: il numero degli schermi si conta da solo. Prototipo: pagina Flussi, menu dei flussi in alto a sinistra.",{size:24}));
  const flussiInfo=[["1","Onboarding",'senape',"Benvenuto, 3 slide, login con Apple o Google"],["2","Avvio e nuovo giro",'lilla',"Home, chi c'è, percorso, checkpoint, posizione, si parte"],["3","Camminata alla cieca",'acido',"Timer, checkpoint con timbro, menu, squadra, regole, passante"],["4","Sosta",'corallo',"Un foglio: categoria, posto, voto, foto"],["5","Mi sono perso",'rosa',"Passante, indizio, mappa 30 s, in difficoltà, nebbia"],["6","Chiusura e rivelazione",'blu',"Tieni premuto, mappa del giro, riepilogo, carta, premiazione"],["7","Collezioni e premium",'verde',"Tarocchi, posti, foto, archivio, premium, profilo"]];
  const riga=AL("HORIZONTAL",{name:"flussi",itemSpacing:18,counterAxisAlignItems:"CENTER"}); W.appendChild(riga);
  flussiInfo.forEach(([n,t,c,s],i)=>{ const scuro=(c==='blu'||c==='verde'); const k=card(c,{r:32,pad:24,gap:8,name:n+" · "+t}); k.resize(260,100); k.counterAxisSizingMode="FIXED"; k.primaryAxisSizingMode="AUTO"; riga.appendChild(k);
    add(k,txt(n,{font:"Black",size:64,color:scuro?'crema':'inchiostro'})); add(k,T(t,28,{color:scuro?'crema':'inchiostro'})); add(k,P(s,{size:16,color:scuro?'crema':'inchiostro'})); add(k,txt(conta(n)+" schermi",{font:"ExtraBold",size:16,upper:true,color:scuro?'crema':'inchiostro'}));
    if(i<flussiInfo.length-1) riga.appendChild(ico("freccia-dx",40)); });
  W.appendChild(P("Dal giro (3) si entra e si esce da Sosta (4) e Mi sono perso (5). Da Collezioni (7) si torna alla Home (2) per un nuovo giro.",{size:20,font:"SemiBold"}));
  const R=AL("HORIZONTAL",{name:"Regole e domande aperte",itemSpacing:24}); W.appendChild(R);
  const blocco=(titolo,fill,righe)=>{ const c=card(fill,{r:32,pad:32,gap:12,name:titolo}); c.resize(880,100); c.counterAxisSizingMode="FIXED"; c.primaryAxisSizingMode="AUTO"; R.appendChild(c); add(c,T(titolo,40)); for (const r of righe) add(c,P("• "+r,{size:18})); };
  blocco("Regole da non rompere",'bianco',["Alla cieca (R4): prima della chiusura niente mappe, coordinate o direzioni. Eccezioni volute: mappa 30 s, “Sono in difficoltà”, nebbia (Pro).","Niente tracciamento continuo: la posizione si legge al tap o quando l'app torna in primo piano.","Ogni punto si salva su disco prima del timbro a schermo (R6), con Annulla 5 s.","Il punteggio non si salva: si ricalcola. Checkpoint +2 (da 200 m), sosta +5, 3/km, passante 0, indizio −5, mappa −15.","Birre: mai nei punti, mai nelle classifiche.","Stile Arcani di strada: colori pieni, tutto tondo (pillole, card 28–32), Rubik, carta crema con grana. Niente ombre piene né angoli a zero."]);
  blocco("Domande aperte",'rosa',["Mascotte cane randagio: forse.","Illustrazioni: Midjourney o illustratore.","Carta del giro: fissa o pescata (ora pescata a caso, fissa per giro).","Prezzo e prova gratis del premium.","Penalità della mappa fissa a −15 e indizio a regole senza AI (decisi da Claude il 13/12).","Checkpoint automatici: notifiche da toccare, niente permesso “Sempre”.","Le mappe negli schermi sono finte: in app è Apple Maps."]);
  return W;
}

// ---------- main ----------
// Rifà solo le sezioni 3-7 incomplete (manca l'ultimo schermo), nello stesso punto in cui le hai messe.
const ULTIMO={"3":"3.7b Passante salvato","4":"4.2 Sosta segnata","5":"5.13 Tutto nebbia","6":"6.7 Vince","7":"7.8 Profilo"};
const COSTR={"3":(f,y)=>sezioneCamminata(f,y),"4":(f,y)=>sezioneSosta(f,y),"5":(f,y)=>sezionePerso(f,y),"6":(f,y)=>sezioneChiusura(f,y),"7":(f,y)=>sezioneHome(f,y)};
const sezioni=flussi=>flussi.children.filter(x=>x.type==="SECTION");
const trova=(flussi,n)=>sezioni(flussi).find(x=>x.name.startsWith(n+" · "));
const nodo=(flussi,nome)=>{ for (const s of sezioni(flussi)){ const f=s.findOne(x=>x.name===nome); if(f) return f; } return null; };
const sovrapposte=(a,b)=>a!==b&&a.x<b.x+b.width&&b.x<a.x+a.width&&a.y<b.y+b.height&&b.y<a.y+a.height;
async function main(){
  const errori=[], rifatte=[];
  const passo=async(nome,fn)=>{ try{ return await fn(); }catch(e){ errori.push(nome+": "+(e&&e.message||e)); console.error(nome,e); return null; } };
  figma.notify("Senza Mappa: controllo e completo i flussi…",{timeout:60000});
  await figma.loadAllPagesAsync();
  const flussi=await figma.getNodeByIdAsync("0:1"), fond=await figma.getNodeByIdAsync("3:4"), mappaPag=await figma.getNodeByIdAsync("3:5");
  if(!flussi||!fond||!mappaPag) throw new Error("Non trovo le pagine Flussi / Fondamenta / Mappa e handoff: il plugin va lanciato sul file Senza Mappa.");
  await figma.setCurrentPageAsync(flussi);
  await initLib();
  await passo("icone",()=>iconeExtra(fond));
  for (const n of ["3","4","5","6","7"]){
    const old=trova(flussi,n);
    if(old&&old.findOne(x=>x.name===ULTIMO[n])) continue;
    const fondo=Math.max(...sezioni(flussi).map(s=>s.y+s.height))+200;
    const X0=old?old.x:0, Y0=old?old.y:fondo; if(old) old.remove();
    const R=await passo(n+" · sezione",()=>COSTR[n](flussi,0));
    if(!R) continue; R.sec.x=X0; R.sec.y=Y0; rifatte.push(n);
    // se ora è più grande e copre un'altra sezione, la sposto sotto
    let giri=0; while(giri++<20){ const altra=sezioni(flussi).find(s=>sovrapposte(R.sec,s)); if(!altra) break; R.sec.y=altra.y+altra.height+200; }
  }
  await passo("collegamenti",async()=>{
    const g3=nodo(flussi,"3.1 Giro in corso");
    await nav(await figma.getNodeByIdAsync("10:716"),g3);
    if(g3){ const parte=t=>g3.findOne(x=>x.type==="INSTANCE"&&(x.name==="Pillola · "+t||x.name==="Bottone · "+t));
      await nav(parte("Chiudi"),nodo(flussi,"6.1 Chiudere il giro?")); await nav(parte("Sosta"),nodo(flussi,"4.1 Sosta")); }
    await nav(nodo(flussi,"Riga · Mi sono perso"),nodo(flussi,"5.1 Mi sono perso"));
    const fsp=flussi.flowStartingPoints.filter(p=>!/^[3-7] · |^Flow /.test(p.name));
    for (const [nome,schermo] of [["3 · Camminata","3.1 Giro in corso"],["4 · Sosta","4.0 Giro in corso"],["5 · Mi sono perso","5.1 Mi sono perso"],["6 · Chiusura","6.0 Giro in corso"],["7 · Collezioni","7.0 Home (con giri chiusi)"]]){ const f=nodo(flussi,schermo); if(f&&!fsp.some(p=>p.nodeId===f.id)) fsp.push({nodeId:f.id,name:nome}); }
    flussi.flowStartingPoints=fsp; });
  await passo("pagina Mappa e handoff",()=>paginaMappa(mappaPag,flussi));
  for (const [t,id] of STYLED){ try{ if(!t.removed) await t.setTextStyleIdAsync(id); }catch(e){} }
  await figma.setCurrentPageAsync(flussi);
  const viste=rifatte.map(n=>trova(flussi,n)).filter(Boolean); if(viste.length) figma.viewport.scrollAndZoomIntoView(viste);
  return {errori,rifatte};
}
main().then(({errori,rifatte})=>{
  const cosa=rifatte.length?"rifatte le sezioni "+rifatte.join(", "):"tutte le sezioni erano già complete";
  if(errori.length) figma.closePlugin("Fatto ("+cosa+"), ma con "+errori.length+" errori: "+errori.join(" | "));
  else figma.closePlugin("Fatto: "+cosa+", mappa dei flussi aggiornata.");
}).catch(e=>{ figma.closePlugin("Errore: "+(e&&e.message||e)); });
