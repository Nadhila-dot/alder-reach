"""Compare real renders at 724 px per view. Writes data and ImageMagick drawing commands.
Anatomical picks are specific to Finch bust/clearance. Never reuse on a different fit.
"""
from pathlib import Path
from math import hypot, atan2, degrees
import csv, hashlib

here=Path(__file__).resolve().parent
stage=here.parents[2]/'previews/characters/bellwether/atlas'
dest=stage/'bust'
assert (dest/'face.npy').read_bytes()==(stage/'clearance/face.npy').read_bytes()
if hashlib.sha256((dest/'face.npy').read_bytes()).hexdigest()!='ae0f46475e9c15818964283f159d32b30296aa7646e7d6e80e8e026853706d94':
    raise ValueError("The skin changed. Pick the manual landmarks again before plotting.")
def rows(p):
    with p.open() as stream:
        return list(csv.DictReader(stream))
reference={(r['view'],r['point']):(float(r['target_x']),float(r['target_y']))
           for r in rows(here.parent/'finch_marks.csv')}
rays={(r['view'],r['point']):(float(r['x']),float(r['y']))
      for r in rows(stage/'clearance/sockets.csv')}
# Hand-read borders from the supplied triptych and matching unretouched renders.
# Values inside a soft shadow are approximate, typically within several pixels.
reference.update({('front',key):pt for key,pt in {
    'upper_l':(300,295),'lower_l':(300,322),'upper_r':(456,292),'lower_r':(456,319),
    'alar_l':(338,403),'alar_r':(417,403),'bow_mid':(378,455),
    'zyg_l':(219,367),'zyg_r':(538,367),'jaw_l':(249,475),'jaw_r':(507,475),
    'chin_l':(308,539),'chin_r':(461,541)}.items()})
reference.update({('side','helix'):(1891,279),('side','lobe'):(1852,414)})
manual={
'front':{'brow_peak_l':(283,263),'brow_peak_r':(474,260),'brow_start_l':(345,280),
'brow_start_r':(412,278),'nostril_l':(359,413),'nostril_r':(400,411),'septum':(379,425),
'alar_l':(340,407),'alar_r':(421,405),'bow_l':(364,455),'bow_r':(391,453),'bow_mid':(377,457),
'corner_l':(325,478),'corner_r':(436,476),'mouth':(379,477),'lower_lip':(379,504),
'chin':(379,563),'zyg_l':(215,367),'zyg_r':(539,367),'jaw_l':(249,475),'jaw_r':(506,475),
'chin_l':(310,539),'chin_r':(454,541)},
'oblique':{'brow_start_r':(1000,278),'brow_peak_r':(1081,258),'tip':(930,397),
'nostril':(977,410),'wing':(1005,406),'corner_l':(945,477),'corner_r':(1034,476),
'lower_lip':(985,504),'chin':(1003,566)},
'side':{'glabella':(1590,266),'nasion':(1601,313),'tip':(1562,392),'wing':(1612,405),
'nostril':(1584,401),'upper_lip':(1591,449),'corner':(1639,469),'lower_lip':(1603,485),
'chin':(1619,528),'menton':(1655,559),'helix':(1893,279),'lobe':(1852,414)}}
picks={(v,k):pt for v,group in manual.items() for k,pt in group.items()}
picks.update(rays)
scale=570-(309+306)/2
draw=['fill none stroke-width 1.4']
with (dest/'landmarks.csv').open('w') as stream:
    w=csv.writer(stream)
    w.writerow(['view','point','method','ref_x','ref_y','mesh_x','mesh_y','dx','dy','error_percent_eye_to_chin'])
    for key,(x,y) in sorted(picks.items()):
        a,b=reference[key]
        w.writerow([*key,'projected' if key in rays else 'manual',a,b,x,y,
                    round(x-a,2),round(y-b,2),round(100*hypot(x-a,y-b)/scale,2)])
        draw.extend([f'stroke "#f5eee1" line {a},{b} {x},{y}',
                     f'stroke "#ff932c" circle {a},{b} {a+3.7},{b}',
                     f'stroke "#28edff" circle {x},{y} {x+2},{y}'])
outline=rows(dest/'contours.csv')
for v in ('front','oblique','side'):
    for key,col in [('reference','#ff932c'),('clay','#28edff')]:
        draw.append('stroke "'+col+'" polyline '+' '.join(r[key]+','+r['y'] for r in outline if r['section']==v))
(dest/'landmarks.mvg').write_text('\n'.join(draw))
pairs=[('IPD','pupil_l','pupil_r',0),('medial canthi','inner_l','inner_r',0),
       ('lateral canthi','outer_l','outer_r',0),('left aperture','upper_l','lower_l',1),
       ('right aperture','upper_r','lower_r',1),('brow rise left','brow_start_l','brow_peak_l',1),
       ('brow rise right','brow_start_r','brow_peak_r',1),('brow height','pupil_l','brow_peak_l',1),
       ('alar width','alar_l','alar_r',0),('nostril centres','nostril_l','nostril_r',0),
       ('midface','pupil_l','septum',1),('philtrum','septum','bow_mid',1),
       ('mouth width','corner_l','corner_r',0),('cheek width estimate','zyg_l','zyg_r',0),
       ('jaw width at 475','jaw_l','jaw_r',0),('chin span estimate','chin_l','chin_r',0),
       ('side orbital depth proxy','glabella','pupil',0),('side tip projection','nasion','tip',0),
       ('side upper lip projection','corner','upper_lip',0),('side lower lip projection','corner','lower_lip',0),
       ('side chin projection','corner','chin',0),('side ear height','helix','lobe',1)]
with (dest/'proportions.csv').open('w') as stream:
    w=csv.writer(stream)
    w.writerow(['span','ref_px','mesh_px','ref_percent_eye_to_chin','mesh_percent_eye_to_chin'])
    for name,a,b,i in pairs:
        v='side' if name.startswith('side') else 'front'
        values=[abs(m[v,a][i]-m[v,b][i]) for m in [reference,picks]]
        w.writerow([name,*[round(x,2) for x in values],*[round(x*100/scale,2) for x in values]])
    # Visible jaw slope is only a 2D proxy. The angle of the bone is hidden.
    for m in (reference,picks):
        x,y=m['front','jaw_l'];u,v=m['front','chin_l']
        print('frontal lower jaw slope',round(degrees(atan2(v-y,u-x)),1))
