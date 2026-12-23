#!/usr/bin/env python3
"""Per-frame cadence from `dumpsys gfxinfo <pkg> framestats` (UTF-8 text): shows a software frame limiter.
usage: framestats.py <file>"""
import sys
from collections import Counter
L=open(sys.argv[1],encoding='utf-8').read().split('\n')
i=[n for n,l in enumerate(L) if l.startswith('Flags,')][0]; h=[x for x in L[i].split(',') if x]
R=[dict(zip(h,map(int,[x for x in l.split(',') if x]))) for l in L[i+1:] if l[:1].isdigit()][:120]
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
for k in ('SwapBuffers','SwapBuffersCompleted','GpuCompleted','SyncStart'):
    v=[(b[k]-a[k])/1e6 for a,b in zip(R[:104],R[1:105])]; print(k,'step med',round(st.median(v),3),'mean',round(st.mean(v),3),'sd',round(st.pstdev(v),3))
v=[(r['SwapBuffersCompleted']-r['Vsync'])/1e6%8.32 for r in R[:104]]; print('swap end phase vs vsync, spread',round(min(v),1),round(max(v),1))
print('fps by present',round(1000/(((R[104]['DisplayPresentTime']-R[0]['DisplayPresentTime'])/1e6)/104),2))
