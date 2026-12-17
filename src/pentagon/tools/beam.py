#!/usr/bin/env python3
# pncheck's PNBEAM file: each picture drawn behind the beam (from S ticks after an INT, each
# row written after the beam read it, before it reads it a frame later): the S that fit,
# as drawn and with the sprites drawn by their rows; the pictures that start too early by their
# sprites (P's fourth number) and those where the beam read a sprite's row with its river's
# row written and the sprite not yet (the sprite missing that frame: it flickers). Usage:
# tools/beam.py beam.txt (PNMACHINE=ZX128: the 128K's beam: 228 ticks a line; PNTURBO as pncheck's)
import sys
import os
B0,L,F={'ZX128':(14365,228,70908),'SCORPTP':(14404,224,70784)}.get(os.environ.get('PNMACHINE'),(17989,224,71680))   # (the Scorpion Turbo+: 64 lines from its INT, 4 ticks on: as the Pentagon's 17989 is 80 lines and 69)
T=int(os.environ.get('PNTURBO','1'))   # PNTURBO=2: the processor's ticks twice the beam's
B0,L,F=B0*T,L*T,F*T
pics=[]; cur=None; starts=[]; nspr=[]
for l in open(sys.argv[1]):
    w=l.split()
    if w[0]=='P': cur=[]; pics.append(cur); starts.append(int(w[2]) if len(w)>2 else -1); nspr.append(int(w[4]) if len(w)>4 else -1)
    else: cur.append((w[0],int(w[1]),int(w[2]),int(w[3]),int(w[4])))
def window(ws):
    lo=-10**9; hi=10**9
    for k,row,rows,a,b in ws:
        for i in range(rows):
            r=row+i
            aa=a+(b-a)*i//rows; bb=a+(b-a)*(i+1)//rows
            Br=B0+L*r
            lo=max(lo,Br+128*T-aa); hi=min(hi,F+Br-bb)
    return lo,hi
def ahead(ws):
    hi=10**9
    for k,row,rows,a,b in ws:
        for i in range(rows):
            r=row+i; bb=a+(b-a)*(i+1)//rows
            hi=min(hi,B0+L*r-bb)
    return hi
def sortspr(ws):
    R=[w for w in ws if w[0]=='R']; S=[w for w in ws if w[0]=='S']
    if not S: return ws
    t=min(w[3] for w in S); out=list(R)
    for k,row,rows,a,b in sorted(S,key=lambda w:w[1]):
        out.append((k,row,rows,t,t+b-a)); t+=b-a
    return out
import collections
res={'cur':[], 'sorted':[]}; dur=[]; ah=0
for ws in pics:
    if len(ws)<100: continue
    dur.append(max(w[4] for w in ws))
    for name,v in (('cur',ws),('sorted',sortspr(ws))):
        lo,hi=window(v); res[name].append((lo,hi))
    if ahead(ws)>=0: ah+=1
n=len(dur); dur.sort()
print('pictures',n,'drawing ticks: median %d, 90%% %d, max %d'%(dur[n//2],dur[int(n*.9)],dur[-1]))
print('ahead of the beam from the INT possible:',ah)
for name,v in res.items():
    ok=[hi-lo for lo,hi in v]
    los=sorted(lo for lo,hi in v); his=sorted(hi for lo,hi in v)
    print(name,': window >= 0:',sum(1 for x in ok if x>=0),' >=5k:',sum(1 for x in ok if x>=5000),' >=10k:',sum(1 for x in ok if x>=10000),
      '| S from (max over pictures) %d, S until (min) %d; median window %d'%(los[-1],his[0],sorted(ok)[n//2]))
    # common S that works for most: count pictures where S in [lo,hi] for candidate S
    best=max(range(15000*T,60000*T,500),key=lambda S:sum(1 for lo,hi in v if lo<=S<=hi))
    print('   best fixed S %d: fits %d of %d'%(best,sum(1 for lo,hi in v if lo<=best<=hi),n))

# the pictures' own starts (P's second number: ticks from the INT to pic_draw): in their windows
bad=0; ss=[]
for ws,S in zip(pics,starts):
    if len(ws)<100 or S<0: continue
    lo,hi=window(ws); ss.append(S)
    if not lo<=S<=hi: bad+=1
if ss: print('own starts: %d..%d; outside their windows: %d of %d'%(min(ss),max(ss),bad,len(ss)))

# by the sprites: pictures, those that start before their windows, by how much at most
early=collections.defaultdict(lambda:[0,0,0]); flick=0; flrows=0
for ws,S,n in zip(pics,starts,nspr):
    if len(ws)<100 or S<0: continue
    lo,hi=window(ws); e=early[n]; e[0]+=1
    if S<lo: e[1]+=1; e[2]=max(e[2],lo-S)
    rw=set()
    for k,row,rows,a,b in ws:
        if k!='R': continue
        for i in range(rows):
            r=row+i
            if S+a+(b-a)*i//rows < B0+L*r+128: rw.add(r)
    hit=0
    for k,row,rows,a,b in ws:
        if k!='S': continue
        for i in range(rows):
            r=row+i
            if r in rw and S+a+(b-a)*i//rows > B0+L*r+128: hit+=1
    if hit: flick+=1; flrows+=hit
if ss:
    if min(nspr)>=0:
        print('by sprites (pictures, too early, the most early by):')
        for n in sorted(early): print('  %2d: %s'%(n,early[n]))
    print('a sprite missing from a frame (its row read with the river new, the sprite not yet): %d pictures, %d rows'%(flick,flrows))
