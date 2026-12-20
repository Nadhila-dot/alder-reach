"""Measure the two exposed cheek arcs in the 2172 × 724 Finch quay plate.

Run in a fit directory. Warm skin against cool sky/water is specific to
these daylight frames. Ignore the ear, stray hairs, collar and beach.
Report horizontal errors at native resolution without aligning the faces.
"""
import csv
from subprocess import run

import numpy as np
from PIL import Image


def arc(path, left, top, bottom, length):
    rgb = np.asarray(Image.open(path).convert('RGB'), dtype=int)
    if rgb.shape != (724, 2172, 3):
        raise ValueError(f'Expected the full three-view plate at {path}')
    area = rgb[top-2:bottom+3, left:left+155]
    skin = (area[:,:,0] - area[:,:,2] > 20) & (area[:,:,0] > 87)
    runs = np.lib.stride_tricks.sliding_window_view(skin, length, axis=1).all(axis=-1)
    if not runs.any(axis=1).all():
        raise ValueError(f'Inspect missing skin silhouette in {path}')
    xs = left + runs.argmax(axis=1)
    # Hair crosses the jaw. Suppress isolated pixels from loose strands.
    edge = np.median(np.lib.stride_tricks.sliding_window_view(xs, 5), axis=1).astype(int)
    if np.any(abs(np.diff(edge)) > 4):
        raise ValueError(f'Inspect discontinuity along the cheek in {path}')
    return edge


def main():
    files = ('target.png', 'original.jpg', 'game.jpg')
    cmd = ['magick']
    with open('cheeks.csv', 'w', newline='') as output:
        table = csv.writer(output)
        table.writerow(('view','y','reference_x','previous_x','current_x'))
        for view, left, top, bottom, length in (
                ('front', 213, 431, 510, 24), ('oblique', 860, 330, 520, 9)):
            xs = np.stack([arc(f,left,top,bottom,length) for f in files], axis=1)
            table.writerows((view,y,*row) for y,row in enumerate(xs,top))
            print(view, 'mean absolute horizontal distance in pixels, previous and current',
                  np.round(abs(xs[:,1:] - xs[:,:1]).mean(axis=0), 2))
            x0 = left - 16
            y0 = (bottom + top)//2 - 123
            cmd += ['(']
            for col, name in enumerate(files):
                cmd += ['(',name,'-crop',f'195x246+{x0}+{y0}','+repage','-resize','200%','-fill','none']
                lines = [(0, '#29f8ff')]
                if col:
                    lines.append((col, '#ffbd33'))
                for index, color in lines:
                    points = ' '.join(f'{2*(x-x0)+1},{2*(y-y0)+1}'
                                      for y,x in enumerate(xs[:,index],top))
                    cmd += ['-stroke',color,'-strokewidth','1.5','-draw','polyline '+points]
                cmd += [')']
            cmd += ['+append', ')']
    run(cmd + ['-append','-gravity','North','-background','#151b20','-splice','0x64',
               '-gravity','NorthWest','-font','Arial-Bold','-pointsize','21','-stroke','none',
               '-fill','#29f8ff','-draw','text 25,40 "REFERENCE"',
               '-fill','#ffbd33','-draw','text 415,40 "PREVIOUS" text 805,40 "UPDATED"',
               '-quality','97','cheeks.jpg'], check=True)


if __name__ == '__main__':
    main()
