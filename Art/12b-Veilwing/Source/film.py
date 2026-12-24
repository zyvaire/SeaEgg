from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
import render as r
import math
r.setup('Veilwing')
r.sc.cycles.samples=3;r.sc.render.use_persistent_data=True;r.sc.use_nodes=False
for frame in range(120):
 t=frame/120
 act='HatchReveal' if frame<60 else 'ForwardSwim'
 r.rig.animation_data.action=next(a for a in r.b.data.actions if a.name.startswith(act))
 r.sc.frame_set(1+(frame*2 if frame<60 else (frame-60)*2%96))
 a=.14+t*1.58;h=.52+.86*math.sin(t*math.pi)
 r.snap('frames/%04d'%frame,(18*math.sin(a),18*math.cos(a),18*h),20.8,768,576,(0,0,.45))
