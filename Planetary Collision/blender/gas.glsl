// Gas, plasma, lightning, shock and flash, marched through space per pixel. The solid picture and its depth come from EEVEE.
#define P(i,r) texelFetch(params, ivec2(i,r), 0)
vec3 h33(ivec3 q){ uvec3 v=uvec3(q)*1664525u+1013904223u; v.x+=v.y*v.z; v.y+=v.z*v.x; v.z+=v.x*v.y; v^=v>>16u; v.x+=v.y*v.z; v.y+=v.z*v.x; v.z+=v.x*v.y; return vec3(v)*(2./4294967295.)-1.; }
float gn(vec3 x){ vec3 f=floor(x); ivec3 i=ivec3(f); f=x-f; vec3 u=f*f*f*(f*(f*6.-15.)+10.);
 #define G(a,b,c) dot(h33(i+ivec3(a,b,c)), f-vec3(a,b,c))
 return mix(mix(mix(G(0,0,0),G(1,0,0),u.x),mix(G(0,1,0),G(1,1,0),u.x),u.y),mix(mix(G(0,0,1),G(1,0,1),u.x),mix(G(0,1,1),G(1,1,1),u.x),u.y),u.z); }
const mat3 M=mat3(0.,.8,.6,-.8,.36,-.48,-.6,-.48,.64);
float fbm(vec3 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*gn(p); p=M*p*2.03+3.1; a*=.52; } return s; }          // about -.5 .. .5
float ridge(vec3 p,int o){ float a=.5,s=0.; for(int i=0;i<o;i++){ s+=a*(1.-abs(gn(p))*2.2); p=M*p*2.07+1.7; a*=.5; } return s; }   // about 0 .. 1
vec3 fireRamp(float T){ T=max(T,0.); return vec3(pow(T,1.6), .46*pow(T,3.1), .20*pow(T,5.6)); }

float te,t,gap,d,Rf,Rs,Rsh; vec4 A,B; vec3 sun;
void add(inout float sig, inout vec3 em, float s, vec3 S){ s=max(s,0.); sig+=s; em+=S*s; }
void medium(vec3 p, out float sig, out vec3 em){
  sig=0.; em=vec3(0); float r=length(p), rho=length(p.yz);
  if(d<0.){                                                        // ---- before the cores go: charged gas bridging the gap, then the splash
    float pull=clamp(1.-gap/9.,0.,1.);
    float half_=max(gap,0.)*.5+.6+rho*rho*.055;                            // the lens-shaped space between the worlds
    float env=smoothstep(half_*1.25,half_*.35,abs(p.x))*exp(-rho*rho/(3.+17.*pull*pull))*pull*pull;
    if(env>.004){ float a=p.x*.22+t*.9; mat2 Ro=mat2(cos(a),-sin(a),sin(a),cos(a)); vec3 q=vec3(p.x*.55,Ro*p.yz);
      q+=.9*vec3(gn(q*.8+t*.5),gn(q*.8+9.),gn(q*.8+17.-t*.4));
      float f=pow(clamp(ridge(q*.62+vec3(t*.7,0,0),5),0.,1.),7.);
      vec3 c=mix(vec3(.30,.16,1.),vec3(1.,.55,.16),smoothstep(-1.6,1.6,p.x+gn(p*.6)*1.5)); c=mix(c,vec3(.75,.9,1.),f*.55);
      add(sig,em,env*(f*1.7+.02),c*(.7+3.2*f+1.6*smoothstep(-.9,0.,te))); }
    if(te>0.){ float rc=1.5+5.4*pow(te,.75); float n=fbm(p*.34+vec3(0,0,te*1.4),5); float s=smoothstep(1.,.35,length(p/vec3(rc*.62,rc,rc))-n*1.1);
      add(sig,em,s*1.3,fireRamp(.62+1.5*n+.75*(1.-r/rc)+.25*te)*4.); }
  } else {
#ifndef POLAR
    float qr=r/Rf; vec3 q=p/Rf;
    if(qr<1.75){
      vec3 w=q*1.7+vec3(3.7,1.3,te*.10); w+=.55*vec3(gn(w*1.3),gn(w*1.3+7.7),gn(w*1.3+13.1));
      float n=fbm(w*1.25,3), b=ridge(w*3.1+vec3(0,0,te*.06),6);
      float lobes=.80+1.05*n+.34*(b-.5), age=smoothstep(1.2,8.,d), hollow=mix(1.,smoothstep(.20,.95,qr+n*.7),age);
      float den=smoothstep(0.,-.20,qr-lobes)*hollow; den*=smoothstep(age*.62-.05,age*.62+.30,b+(1.-age)*.35);
      float heat=1.15*exp(-d*.75)+.70*exp(-d*.045);
      float T=heat*(.92-.66*qr+1.9*(b-.58)+.9*n); T=T>0.?1.25*(1.-exp(-T/1.05)):0.;
      add(sig,em,den*mix(17.,4.6,age)/Rf, fireRamp(T)*2.6 + vec3(.006,.002,.005));
      float n2=fbm(q*.9+21.,3); float vr=qr-1.02-.9*n-.8*n2, v=exp(-vr*vr*mix(30.,11.,age))*pow(clamp(b+.12,0.,1.),mix(5.,8.5,age))*1.7*smoothstep(1.75,1.35,qr);        // ionised veil outside the fire; it becomes the nebula
      vec3 c=mix(vec3(.62,.10,.95),vec3(.05,.62,.95),smoothstep(-.7,.7,q.x+n*1.4)); c=mix(c,vec3(1.,.42,.22),smoothstep(.62,.95,b)*.45);
      add(sig,em,v*mix(.75,1.4,age)/Rf, c*mix(2.2,.75,smoothstep(0.,5.,d)));
    }
#ifndef SPRITE
    float kr=r/(3.1+.18*sin(t*2.)); add(sig,em,exp(-kr*kr)*.9+.12*exp(-kr*1.35),(vec3(1.,.62,.28)+.6*fbm(p*.8+t*.4,4))*(9.+12.*exp(-d)));   // the new core
#endif
#endif
  }
#ifndef SPRITE
  if(te>.05){                                                      // ---- the blast ring: rock and plasma thrown out along the plane of contact
    vec3 dir=vec3(p.yz/max(rho,.01),0.); float th=d<0.?.12+1.5*pow(max(1.-rho/Rsh,0.),1.5):(.30+.011*rho)*(1.+.06*d);
    float x=p.x-gn(vec3(dir.xy*1.6,rho*.03+4.))*rho*.16-rho*rho*(d<0.?.010:.0015);
    float slab=exp(-x*x/(th*th));
    if(slab>.01 && rho<Rsh*1.05){
      float n=ridge(vec3(dir.xy*8.5,rho*.040-te*.30),6), f=fbm(vec3(dir.xy*30.,rho*.11-te*.6),4);
      float lead=smoothstep(Rsh,Rsh*.90,rho)*mix(.35,1.,smoothstep(Rsh*.35,Rsh*.92,rho));
      float fade=d<0.?1.:exp(-d*.55);
      float den=slab*lead*smoothstep(.50,.82,n+f*.8)*fade;
      vec3 S=fireRamp((d<0.?1.25:1.18*exp(-d*.10))-.25*rho/Rsh+.6*f+1.7*(n-.62))*(d<0.?1.5:1.9)*vec3(1.15,.82,.58);
      S=mix(S,vec3(.30,.65,1.)*2.4,smoothstep(.93,1.,rho/Rsh)*.65);
      add(sig,em,den*(d<0.?.8:.55),S);
    }
    if(d>5. && rho<46. && abs(p.x)<4.){                            // what falls back settles into a turning disc
      float a=atan(p.z,p.y)+(te-4.)*6./pow(rho+4.,1.1)-9./(rho*.12+1.); vec3 e=vec3(cos(a),sin(a),0.);
      float n=fbm(vec3(e.xy*2.2,rho*.55),5), k=smoothstep(7.,11.,rho)*smoothstep(44.,17.,rho)*smoothstep(5.,8.5,d);
      float h=.35+.02*rho; add(sig,em,exp(-p.x*p.x/(h*h))*k*smoothstep(-.10,.32,n)*.75,mix(vec3(1.,.46,.13),vec3(.45,.32,.85),smoothstep(12.,34.,rho))*(1.0+13.*exp(-rho*.13)));
    }
  }
#endif
}
vec2 hit(vec3 o, vec3 v, float R){ float b=dot(o,v), h=b*b-dot(o,o)+R*R; if(h<0.) return vec2(1e9,-1e9); h=sqrt(h); return vec2(-b-h,-b+h); }
vec3 atmosphere(vec3 ro, vec3 rd, float zmax, vec4 S, vec4 O, vec3 day, vec3 dusk, float k){
  vec3 o=ro-S.xyz; float R=S.w; vec2 h=hit(o,rd,R*1.32); h.x=max(h.x,0.); h.y=min(h.y,zmax); if(h.y<=h.x) return vec3(0);
  vec3 ax=normalize(O.xyz-S.xyz), s=vec3(0); float ds=(h.y-h.x)/28., pull=clamp(1.-gap/9.,0.,1.);
  for(int i=0;i<28;i++){ vec3 p=o+rd*(h.x+ds*(float(i)+.5)); float r=length(p); vec3 n=p/r; float c=max(dot(n,ax),0.);
    float H=R*.022*(1.+pull*pull*5.*pow(c,5.));                    // the air is drawn up toward the other world
    float den=exp(-max(r-R*(1.004+pull*pull*.17*c*c*c),0.)/H), l=smoothstep(-.22,.45,dot(n,sun));
    s+=den*ds*(mix(dusk*.9,day,smoothstep(.0,.5,dot(n,sun)))*l*1.25+day*.02+pull*pull*pow(c,7.)*mix(day,vec3(.8,.75,1.),.5)*1.4); }
  return s*k/R;
}
void main(){
  vec2 px=gl_FragCoord.xy, uv=px/res; vec4 a=P(0,0),b=P(1,0),c=P(2,0),e=P(3,0); te=a.w; t=b.w; gap=c.w; d=e.w; A=P(4,0); B=P(5,0); sun=P(6,0).xyz; float flash=P(6,0).w;
  vec4 g=P(7,0), k=P(8,0); Rs=g.z; Rf=k.x; Rsh=k.y; vec3 ro=a.xyz, fwd=b.xyz;
  vec3 rd=normalize(fwd+c.xyz*(uv.x*2.-1.)+e.xyz*(uv.y*2.-1.)); float cz=dot(rd,fwd);
#ifdef POLAR
  { float an=uv.x*6.2831853, rr=mix(Rs,Rsh*1.05,uv.y); ro=vec3(-14.,rr*cos(an),rr*sin(an)); rd=vec3(1.,0.,0.); }    // the sheet laid out flat: across = angle, up = distance
#endif
  // light bends around the shock front, and faintly around the worlds as they close
  float tc=-dot(ro,rd), bb=length(ro+rd*tc); vec2 q=uv; vec2 out_=normalize(px-g.xy+1e-4)/res*res.y;
  if(d>0.){ float w=(bb-Rs)/(.05*Rs+1.); q-=out_*exp(-w*w)*.030*exp(-d*.35); }
  vec3 col=texture(beauty,q).rgb; float z=texture(depthTex,q).r; float zmax=min(z,5000.)/cz; bool sky=z>4000.;
  if(te<DET+.06){ col+=atmosphere(ro,rd,zmax,A,B,vec3(.16,.34,1.),vec3(.75,.22,.45),2.1); col+=atmosphere(ro,rd,zmax,B,A,vec3(1.,.80,.46),vec3(1.,.36,.12),1.7); }
  // march the gas
  float Rb=d<0.?max(te>0.?Rsh*1.06:0.,16.):max(Rf*1.75,min(Rsh*1.06,95.)); vec2 h=hit(ro,rd,Rb); h.x=max(h.x,.05); h.y=min(h.y,zmax);
  float tr=1.; vec3 L=vec3(0);
  if(h.y>h.x && (gap<9.||te>0.)){
    float base=d<0.?.42:Rf*.042, j0=fract(52.9829189*fract(dot(px+5.588238*mod(k.w,64.),vec2(.06711056,.00583715))));
    float trS=0.; vec3 LS=vec3(0);
    for(int m=0;m<3;m++){ float j=fract(j0+float(m)*.381966); tr=1.; L=vec3(0); float s=h.x+j*base*.6;
    for(int i=0;i<260&&s<h.y&&tr>.012;i++){
      vec3 p=ro+rd*s; float r=length(p), rho=length(p.yz), ds=base;
      float inner=d<0.?max(r-9.,0.):max(r-Rf*1.7,0.), slab=max(abs(p.x)-(.6+.13*rho),0.)/max(abs(rd.x),.08);
      if(te>0.) ds=inner>0.?clamp(min(slab,inner)*.7,.24+.008*rho,9.):(slab<=0.?min(base,.28+.010*rho):min(base,max(slab*.8,.3)));
      ds*=.65+.7*fract(j*7.13+float(i)*.61803);
      float sig; vec3 em; medium(p,sig,em);
      if(sig>1e-4){ float at=exp(-sig*ds); L+=tr*em/sig*(1.-at); tr*=at; }
      s+=ds;
    } trS+=tr/3.; LS+=L/3.; }
    tr=trS; L=LS;
  }
  col=col*tr+L;
#if defined(SPRITE) || defined(POLAR)
  frag=vec4(max(L,0.),1.-tr); return;
#endif
  // shock front: a thin bright shell, seen mostly at its rim
  if(d>0.&&d<7.){ float w=(bb-Rs)/(.012*Rs+.12), in_=smoothstep(Rs,Rs*.55,bb); float n=.65+.7*fbm(normalize(ro+rd*tc)*7.,4);
    float I=(exp(-w*w)+.20*exp(-max(-w,0.)*.16)*step(w,0.)*(1.-in_))*n*exp(-d*.62)*k.z; if(tc<zmax&&tc>0.) col+=vec3(.34,.66,1.)*I*3.2; }
  // lightning and burning trails
  int ns=int(P(9,0).x); vec3 arc=vec3(0);
  for(int i=0;i<ns;i++){ vec4 u=P(i,1), v=P(i,2); vec2 ab=v.xy-u.xy, ap=px-u.xy; float m=clamp(dot(ap,ab)/max(dot(ab,ab),1e-3),0.,1.); float D=length(ap-ab*m); vec4 cc=P(i,3);
    if(D>v.w*26.) continue; float zz=mix(u.z,cc.w,m); if(zz>z*1.01+.3) continue; float w=v.w*mix(P(i,4).x,P(i,4).y,m), x=D/max(w,.35);
    arc+=cc.rgb*u.w*min(w/.35,1.)*(exp(-x*x)*3.+.11/(1.+x*x*.25)*smoothstep(26.,8.,D/v.w)); }
  col+=arc*mix(1.,tr,.75);
  // the flash: brightest in the middle so the shape of the blast survives it
  if(flash>.001){ float D=length((px-g.xy)/res.y); col+=vec3(1.,.93,.82)*flash*(16.*exp(-D*D*26.)+1.5/(1.+D*D*34.)); }
  if(te>-.04&&te<.5){ float D=length((px-g.xy)/res.y), f=exp(-abs(te)*9.); col+=vec3(.75,.88,1.)*f*(9.*exp(-D*D*420.)+.5/(1.+D*D*90.)); }
  frag=vec4(max(col,0.),1.);
}
