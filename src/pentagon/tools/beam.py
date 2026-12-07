#!/usr/bin/env python3
# pncheck's PNBEAM file: each picture drawn behind the beam (from S ticks after an INT, each
# row written after the beam read it, before it reads it a frame later): the S that fit,
# as drawn and with the sprites drawn by their rows. Usage: tools/beam.py beam.txt
import sys
B0=17989; L=224; F=71680
pics=[]; cur=None; starts=[]
for l in open(sys.argv[1]):
    w=l.split()
    if w[0]=='P': cur=[]; pics.append(cur); starts.append(int(w[2]) if len(w)>2 else -1)
    else: cur.append((w[0],int(w[1]),int(w[2]),int(w[3]),int(w[4])))
def window(ws):
    lo=-10**9; hi=10**9
    for k,row,rows,a,b in ws:
        for i in range(rows):
            r=row+i
            aa=a+(b-a)*i//rows; bb=a+(b-a)*(i+1)//rows
            Br=B0+L*r
            lo=max(lo,Br+128-aa); hi=min(hi,F+Br-bb)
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
    best=max(range(15000,60000,500),key=lambda S:sum(1 for lo,hi in v if lo<=S<=hi))
    print('   best fixed S %d: fits %d of %d'%(best,sum(1 for lo,hi in v if lo<=best<=hi),n))

# the pictures' own starts (P's second number: ticks from the INT to pic_draw): in their windows
bad=0; ss=[]
for ws,S in zip(pics,starts):
    if len(ws)<100 or S<0: continue
    lo,hi=window(ws); ss.append(S)
    if not lo<=S<=hi: bad+=1
if ss: print('own starts: %d..%d; outside their windows: %d of %d'%(min(ss),max(ss),bad,len(ss)))
