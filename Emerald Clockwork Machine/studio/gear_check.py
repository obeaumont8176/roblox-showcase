# Solves the gear layout, then turns every meshing pair through a full tooth cycle and checks no teeth overlap.
from math import *
M=.25
def pol(a,r): a=radians(a); return (r*sin(a), r*cos(a))
def d(p,q): return hypot(p[0]-q[0],p[1]-q[1])
def ang(p,q): return atan2(q[0]-p[0],q[1]-p[1])      # clockwise from top
def meet(p,a,q,b,s):                                   # point a from p and b from q
    L=d(p,q); x=(a*a-b*b+L*L)/(2*L); h=sqrt(a*a-x*x); ux,uy=(q[0]-p[0])/L,(q[1]-p[1])/L
    return (p[0]+ux*x-s*uy*h, p[1]+uy*x+s*ux*h)
C=(0,0); A=pol(300,7.5); D=pol(50,6)
def at(p,r,R,s): return meet(C,R,p,r,s)               # distance R from centre, r from p
G=at(A,9.5,7.2,1); E=at(D,7.25,6.5,-1); K=at(E,6.25,8.2,-1)
H=at(G,5.5,8.4,-1); I=at(H,5.5,8.4,-1); J=at(I,4.5,7.3,-1)
P=dict(C=C,A=A,D=D,G=G,E=E,K=K,H=H,I=I,J=J)
for k,v in P.items(): print(k,'%.4f, %.4f'%v,'r=%.2f ang=%.1f'%(hypot(*v),degrees(atan2(*v))%360))
# name: shaft, teeth, layer
W=dict(C0=('C',16,0),A0=('A',44,0),G0=('G',32,0),C1=('C',30,1),D1=('D',18,1),D2=('D',32,2),E2=('E',26,2),K2=('K',24,2),G2=('G',20,2),H2=('H',24,2),I2=('I',20,2),J2=('J',16,2))
pairs=[('C0','A0'),('A0','G0'),('C1','D1'),('D2','E2'),('E2','K2'),('G2','H2'),('H2','I2'),('I2','J2')]
for a in W:
    for b in W:
        if a<b and W[a][2]==W[b][2]:
            g=d(P[W[a][0]],P[W[b][0]])-(W[a][1]+W[b][1])*M/2
            print(a,b,'gap %.3f'%g, 'MESH' if (a,b) in pairs or (b,a) in pairs else ('ok' if g>.5 else 'CLASH'))
FRONT='HIJ'
for s in P:
    for w,(q,n,l) in W.items():
        if q!=s and (l==2 or s not in FRONT) and d(P[s],P[q])<n*M/2+.25+.45: print('shaft',s,'hits',w,d(P[s],P[q])-n*M/2)
# tooth profile (half widths) at root, pitch, tip
def tooth(n,k,rot,c,m,internal=False):
    r=n*m/2; p=pi*m; t=rot+2*pi*k/n; o=[]
    prof=[(-1.15,.31),(0,.22),(.9,.115)]
    if internal: prof=[(1.15,.31),(0,.22),(-.9,.115)]
    pts=[(r+y*m,-w*p) for y,w in prof]+[(r+y*m,w*p) for y,w in reversed(prof)]
    s,co=sin(t),cos(t)
    return [(c[0]+y*s+x*co, c[1]+y*co-x*s) for y,x in pts]
def sat(a,b):
    best=9
    for poly in(a,b):
        for i in range(len(poly)):
            x1,y1=poly[i];x2,y2=poly[(i+1)%len(poly)]; nx,ny=y2-y1,x1-x2; L=hypot(nx,ny); nx/=L;ny/=L
            pa=[x*nx+y*ny for x,y in a]; pb=[x*nx+y*ny for x,y in b]
            o=min(max(pa),max(pb))-max(min(pa),min(pb)); best=min(best,o)
            if best<=0: return best
    return best
def check(na,nb,phi,m=M,internal=False):
    R=(nb-na if internal else na+nb)*m/2; ca=(0,0)
    if internal: ca,cb=(R*sin(phi),R*cos(phi)),(0,0)
    else: cb=(R*sin(phi),R*cos(phi))
    worst=-9
    for s in range(24):
        a=2*pi/na*s/24; pa=((phi-a)*na/2/pi)%1
        th=phi if internal else phi+pi
        pb=(pa+.5)%1 if internal else (.5-pa)%1
        b=th-pb*2*pi/nb
        near=lambda n,rot,t:[round((t-rot)*n/2/pi)+i for i in range(-3,4)]
        for i in near(na,a,phi):
            for j in near(nb,b,th): worst=max(worst,sat(tooth(na,i,a,ca,m),tooth(nb,j,b,cb,m,internal)))
    return worst
for a,b in pairs: print(a,b,'overlap %.4f'%check(W[a][1],W[b][1],ang(P[W[a][0]],P[W[b][0]])))
print('ring',check(12,96,1,internal=True)); print('motion',check(12,36,1,5/24),check(10,40,1,.2))

