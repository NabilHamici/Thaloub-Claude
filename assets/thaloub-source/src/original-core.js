/* ===== Thaloob rig core (pure: no DOM). Units = SVG user units of the *_parts.svg files. ===== */
const U=2.35,RAD=Math.PI/180;
const norm=a=>((a+180)%360+360)%360-180;
const ang=(p,q)=>Math.atan2(q[1]-p[1],q[0]-p[0])/RAD;
const dist=(p,q)=>Math.hypot(q[0]-p[0],q[1]-p[1]);
const out=(sg,a)=>sg>0?90-a:90+a;      // arm angle: 0 = hanging, 90 = horizontal outward, 180 = straight up (screen-space, y down)
const fw=a=>90-a;                       // side view facing right: + = forward
/* Pivots measured from the client's layer bounding boxes. L = the arm/leg on screen-right in the rest pose. */
const VW={
 front:{fx:94,fy:150,neck:[94.5,48],earL:[103,15.5],earR:[79,24],tail:[76,102],eyes:[95,22],mouth:[97,34],
  armL:{s:[111,48],e:[121,66],w:[130,81]},armR:{s:[75,48.5],e:[65.5,66],w:[55,82]},
  legL:{h:[99,104],k:[99,125],a:[99.5,146]},legR:{h:[89,104],k:[89,125],a:[89,146]}},
 side:{fx:108,fy:150,neck:[105,50],earL:[111,15.5],earR:[92,24],tail:[84,103],eyes:[113,22],mouth:[115,38],
  armL:{s:[116,50.5],e:[123,68.5],w:[131,88]},armR:{s:[85,51.5],e:[76,68],w:[67,86]},
  legL:{h:[106,105],k:[106,127],a:[106,148]},legR:{h:[98,105],k:[98.5,127],a:[98.5,148]}}};
const HAND_LEN=12;                     // wrist -> paw tip, units
for(const v of Object.values(VW))for(const k of['armL','armR']){const a=v[k];a.rU=ang(a.s,a.e);a.rL=ang(a.e,a.w);a.l1=dist(a.s,a.e);a.l2=dist(a.e,a.w)}
const mat=()=>new DOMMatrix();
const rotAt=(p,a)=>mat().translate(p[0],p[1]).rotate(0,0,a).translate(-p[0],-p[1]);
const sclY=(py,k)=>mat().translate(0,py).scale(1,k).translate(0,-py);

function base(){return{by:0,brot:0,sx:1,sy:1,hr:0,hx:0,hy:0,el:0,er:0,tr:0,blink:0,mouth:0,lx:0,ly:0,brush:0,flick:0,
 aL:{u:out(1,7),l:out(1,3),h:0},aR:{u:out(-1,7),l:out(-1,3),h:0},lgL:{h:0,k:0,a:0},lgR:{h:0,k:0,a:0}}}
const arm=(sg,a,b,h=0)=>({u:out(sg,a),l:out(sg,b),h});
const S0=()=>({X:430,Y:655,jy:0,asx:1,asy:1,facing:1,tuck:0,ik:null,k:0,flick:0});

/* ---- poses: (t, J, S) mutate a default joint set ---- */
const POSE={
 idle(t,J){const b=Math.sin(t*2.4);J.sy=1+.012*b;J.sx=1-.006*b;J.tr=6*Math.sin(t*1.7);J.hr=1.5*Math.sin(t*1.1);
  J.er=Math.max(0,Math.sin(t*.8))**24*10;J.el=-(Math.max(0,Math.sin(t*.8+2))**24)*8;J.aL.u=out(1,7+2*b);J.aR.u=out(-1,7+2*Math.sin(t*2.4+1))},
 wave(t,J){J.aL=arm(1,128,160+22*Math.sin(t*9),12*Math.sin(t*9));J.hr=5;J.brot=2*Math.sin(t*3);J.mouth=.5;J.tr=14*Math.sin(t*5);J.by=-Math.abs(Math.sin(t*3))*.8;J.lx=1},
 talk(t,J){J.mouth=.15+.85*Math.abs(Math.sin(t*8.5)*Math.cos(t*2.1));J.hy=-.5*Math.abs(Math.sin(t*4.2));J.hr=2*Math.sin(t*2.6);
  J.aL=arm(1,24+10*Math.sin(t*3),52+14*Math.sin(t*3+1));J.aR=arm(-1,16+6*Math.sin(t*2.2),40+8*Math.sin(t*2.2));J.tr=8*Math.sin(t*2)},
 hmm(t,J){J.hr=-9;J.hx=-.8;J.ly=-1;J.lx=-1;J.aL=arm(1,38,150+4*Math.sin(t*2),10);J.mouth=.1;J.tr=3*Math.sin(t*1.2);J.brot=-2},
 point(t,J){J.aL=arm(1,88,92,0);J.hr=-6;J.lx=1;J.brot=3;J.mouth=.35;J.tr=6*Math.sin(t*3);J.aL.u=out(1,86+2*Math.sin(t*4))},
 paint(t,J){J.aL=arm(1,66,112+16*Math.sin(t*5),14*Math.sin(t*5+1));J.brush=1;J.brot=3*Math.sin(t*2.5);J.hr=5+2*Math.sin(t*2.5);J.mouth=.3;J.lx=1;J.ly=-.5;J.tr=10*Math.sin(t*2.5)},
 giggle(t,J){J.by=-Math.abs(Math.sin(t*14))*1.6;J.brot=4*Math.sin(t*28);J.blink=.85;J.mouth=1;J.aL=arm(1,30,128);J.aR=arm(-1,30,128);J.tr=20*Math.sin(t*14)},
 cheer(t,J){J.aL=arm(1,150,166+10*Math.sin(t*10));J.aR=arm(-1,150,166+10*Math.sin(t*10+1.5));J.mouth=1;J.blink=.7;J.tr=20*Math.sin(t*9)},
 jumpUp(t,J){J.aL=arm(1,142,162);J.aR=arm(-1,142,162);J.mouth=.9;J.blink=.5;J.tr=-12},
 run(t,J){const p=t*10,A=Math.sin(p),B=-A;
  for(const[k,s]of[['lgL',A],['lgR',B]]){const h=-40*s,kn=8+44*Math.max(0,Math.cos(s>=0===(k==='lgL')?p:p+Math.PI));J[k]={h,k:kn,a:-(h+kn)*.6}}
  const f=(k,af)=>({u:fw(af),l:fw(af)-55,h:0});J.aL=f('L',-42*A);J.aR=f('R',42*A);
  J.by=-Math.abs(Math.sin(p))*2.2;J.brot=7;J.hr=-3;J.tr=10+6*Math.sin(p);J.mouth=.5;J.lx=1},
 stumble(t,J,S){const k=S.k,lean=28*Math.sin(Math.min(1,k*1.6)*Math.PI/2)*(1-Math.max(0,(k-.6)/.4));
  J.brot=lean;J.hr=-8*(k>0);J.mouth=.7;J.blink=0;
  J.aL={u:fw(70+60*Math.sin(t*18)),l:fw(70+60*Math.sin(t*18))-30,h:0};J.aR={u:fw(-20-50*Math.sin(t*18)),l:fw(-20-50*Math.sin(t*18))-30,h:0};
  J.lgL={h:-34,k:10,a:0};J.lgR={h:24*(1-k),k:30,a:0};J.tr=24+14*Math.sin(t*18)}
};
const POSE_VIEW={idle:'front',wave:'front',talk:'front',hmm:'front',point:'front',paint:'front',giggle:'front',cheer:'front',jumpUp:'front',run:'side',stumble:'side'};

function blend(c,t,k){for(const key in t){if(typeof t[key]==='object')blend(c[key],t[key],k);else c[key]+=(t[key]-c[key])*k}}
function ik(a,sg,t){ // two-bone IK in the body-local rest frame; returns absolute angles for upper and lower arm
 const s=a.s;let dx=t[0]-s[0],dy=t[1]-s[1],d0=Math.hypot(dx,dy)||1e-3,d=Math.min(a.l1+a.l2-.01,Math.max(Math.abs(a.l1-a.l2)+.01,d0));
 const a0=Math.atan2(dy,dx),A=Math.acos(Math.max(-1,Math.min(1,(a.l1*a.l1+d*d-a.l2*a.l2)/(2*a.l1*d))));let best=null;
 for(const sig of[1,-1]){const au=a0+sig*A,ex=s[0]+a.l1*Math.cos(au),ey=s[1]+a.l1*Math.sin(au),sc=ey+sg*ex*.6;if(!best||sc>best.sc)best={sc,au,ex,ey}}
 const wx=s[0]+dx/d0*d,wy=s[1]+dy/d0*d;return{u:best.au/RAD,l:Math.atan2(wy-best.ey,wx-best.ex)/RAD}}

/* render: computes every part's local matrix; set(view,partName,DOMMatrix) writes them. Returns debug joint points (stage px). */
function render(view,J,S,set){
 const D=VW[view],f=[D.fx,D.fy],dbg=[];
 const Vm=mat().translate(S.X,S.Y-S.jy).scale(S.facing*U,U).translate(-f[0],-f[1]);set(view,'__view',Vm);
 const Br=mat().translate(0,J.by).multiply(mat().translate(f[0],f[1]).rotate(0,0,J.brot).scale(J.sx*S.asx,J.sy*S.asy).translate(-f[0],-f[1]));
 const P=(m,p)=>{const q=Vm.multiply(m).transformPoint(new DOMPoint(p[0],p[1]));dbg.push([q.x,q.y])};
 set(view,'Body',Br);set(view,'Tail',Br.multiply(rotAt(D.tail,J.tr)));
 const H=Br.multiply(rotAt(D.neck,J.hr)).multiply(mat().translate(J.hx,J.hy));set(view,'Head',H);P(Br,D.neck);
 set(view,'Ear_Left',H.multiply(rotAt(D.earL,J.el)));set(view,'Ear_Right',H.multiply(rotAt(D.earR,J.er)));
 set(view,'Eyes',H.multiply(mat().translate(J.lx*1.1,J.ly*.8)).multiply(sclY(D.eyes[1],1-.9*J.blink)));
 set(view,'Mouth',H.multiply(sclY(D.mouth[1],1+J.mouth*.14)).multiply(mat().translate(0,J.mouth*.7)));
 for(const k of['L','R']){const sg=k==='L'?1:-1,a=D['arm'+k],A=J['a'+k],nm=k==='L'?'Left':'Right';let au=A.u,al=A.l,hh=A.h+(k==='L'?J.flick+S.flick:0);
  if(S.ik&&S.ik.arm===k&&S.ik.w>0){const inv=Vm.multiply(Br).inverse(),t=inv.transformPoint(new DOMPoint(S.ik.x,S.ik.y)),
    d=Math.hypot(t.x-a.s[0],t.y-a.s[1])||1,w=[t.x-(t.x-a.s[0])/d*HAND_LEN,t.y-(t.y-a.s[1])/d*HAND_LEN],r=ik(a,sg,w);
   au+=norm(r.u-au)*S.ik.w;al+=norm(r.l-al)*S.ik.w;S.ik.dbgT=[t.x,t.y]}
  const ru=norm(au-a.rU),rl=norm(norm(al-a.rL)-ru),Us=Br.multiply(rotAt(a.s,ru)),Lo=Us.multiply(rotAt(a.e,rl)),Ha=Lo.multiply(rotAt(a.w,hh));
  set(view,`Arm_${nm}_Upper`,Us);set(view,`Arm_${nm}_Lower`,Lo);set(view,`Arm_${nm}_Hand`,Ha);P(Br,a.s);P(Us,a.e);P(Lo,a.w);if(k==='L')set(view,'Brush',Ha)}
 const tk=S.tuck;
 for(const k of['L','R']){const D2=D['leg'+k],G=J['lg'+k],nm=k==='L'?'Left':'Right',sg=k==='L'?-1:1;
  const hh=G.h+sg*26*tk,kk=G.k+(k==='L'?60:40)*tk,aa=G.a-sg*8*tk;
  const Up=Br.multiply(rotAt(D2.h,hh)),Lo=Up.multiply(rotAt(D2.k,kk)),Fo=Lo.multiply(rotAt(D2.a,aa));
  set(view,`Leg_${nm}_Upper`,Up);set(view,`Leg_${nm}_Lower`,Lo);set(view,`Leg_${nm}_Foot`,Fo);P(Br,D2.h);P(Up,D2.k);P(Lo,D2.a)}
 return dbg}
if(typeof module!=='undefined')module.exports={U,VW,POSE,POSE_VIEW,base,S0,blend,render,out,fw,arm,norm,HAND_LEN};