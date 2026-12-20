"""Compare hand-picked landmarks in unwarped 2172 x 724 Godot triptychs.

Run in an evidence folder with marks.csv, target.png and one JPG per pass.
Coordinates are pixels from the top left of the full strip, including for
the second and third views. No per-view registration after the camera cut.
"""
import csv
from collections import defaultdict
from math import hypot
from statistics import mean
from subprocess import run

with open('marks.csv') as source:
    table = csv.DictReader(source)
    rows = list(table)
    names = [col[:-2] for col in table.fieldnames[4::2]]
with open('errors.csv','w') as output:
    csvout = csv.writer(output)
    csvout.writerow(['pass','view','landmark','dx','dy','distance_px'])
    for name in names:
        error = defaultdict(list)
        draw = []
        for row in rows:
            x, y = int(row['target_x']), int(row['target_y'])
            u, v = int(row[name+'_x']), int(row[name+'_y'])
            dx, dy = u-x, v-y
            dist = hypot(dx,dy)
            error[row['view']].append(dist)
            csvout.writerow([name,row['view'],row['point'],dx,dy,round(dist,2)])
            draw += [f'stroke white stroke-width 1 line {x},{y} {u},{v}',
                     f'stroke #29f8ff stroke-width 2 circle {x},{y} {x+6},{y}',
                     f'stroke #ffbd33 stroke-width 2 line {u-4},{v} {u+4},{v} line {u},{v-4} {u},{v+4}']
        print(name, {k:(len(d),round(mean(d),1),round(max(d),1)) for k,d in error.items()})
        run(['magick',name+'.jpg','-fill','none','-draw',' '.join(draw),'-quality','97',name+'-points.jpg'],check=True)
        run(['magick','target.png',name+'.jpg','-compose','blend','-define','compose:args=50','-composite','-quality','97',name+'-overlay.jpg'],check=True)
