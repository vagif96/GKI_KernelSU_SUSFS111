#!/usr/bin/env python3
"""Per-frame cadence from `dumpsys gfxinfo <pkg> framestats` (UTF-8 text): shows a software frame limiter.
usage: framestats.py <file>"""
import sys
from collections import Counter
L=open(sys.argv[1],encoding='utf-8').read().split('\n')
i=[n for n,l in enumerate(L) if l.startswith('Flags,')][0]; h=[x for x in L[i].split(',') if x]
R=[dict(zip(h,map(int,[x for x in l.split(',') if x]))) for l in L[i+1:i+1+next(n for n,l in enumerate(L[i+1:]) if l.startswith('---PROFILEDATA'))]]
print('frame interval',Counter(round(r['FrameInterval']/1e6,1) for r in R),'target',Counter(round(r['WorkloadTarget']/1e6,1) for r in R))
for k in ('IntendedVsync','Vsync','SwapBuffers','DisplayPresentTime'):
    v=[r[k] for r in R]; print(k,sorted(Counter(round((b-a)/8.32e6) for a,b in zip(v,v[1:])).items()))
p=R[0]
print('n int  dIv  dV   dPres | V->start syncwait swap lat(present-Iv) dl')
for n,r in enumerate(R):
    f=lambda a,b:(r[a]-r[b])/1e6
    print(n,round(r['FrameInterval']/1e6,1),*(f"{(r[k]-p[k])/1e6:6.1f}" for k in('IntendedVsync','Vsync','DisplayPresentTime')),'|',*(f"{x:5.1f}" for x in (f('HandleInputStart','Vsync'),f('SyncStart','SyncQueued'),f('SwapBuffersCompleted','SwapBuffers'),f('DisplayPresentTime','IntendedVsync'),f('GpuCompleted','SwapBuffers'))),r['InputEventId']!=0)
    p=r
import statistics as st
print('=====')
R=[r for r in R if r['FrameInterval']<9e6]  # frames paced for 120 Hz
print('120 Hz frames',len(R))
for k in ('SwapBuffers','SwapBuffersCompleted','GpuCompleted','SyncStart'):
    v=[(b[k]-a[k])/1e6 for a,b in zip(R,R[1:])]; print(k,'step med',round(st.median(v),3),'mean',round(st.mean(v),3),'sd',round(st.pstdev(v),3))
v=[(r['SwapBuffersCompleted']-r['Vsync'])/1e6%8.32 for r in R]; print('swap end phase vs vsync, spread',round(min(v),1),round(max(v),1))
d=sorted((b['DisplayPresentTime']-a['DisplayPresentTime'])/1e6 for a,b in zip(R,R[1:]) if 0<b['DisplayPresentTime']-a['DisplayPresentTime']<4e7)
print('present steps ms',sorted(Counter(round(x,1) for x in d).items()),'fps',round(1000/st.mean(d),1))
print('swap wait ms med',round(st.median((r['SwapBuffersCompleted']-r['SwapBuffers'])/1e6 for r in R),2))
