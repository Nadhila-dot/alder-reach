"""Check the sagittal contour on the matched Finch quay shots.

From brow to the turn under the chin, measure the first continuous run
of nine skin pixels against sky or water. Below the lip the beach also
has a warm hue, so exclude it by the red-green difference. This simple
segmentation only applies to these particular camera and lighting cuts.
"""
import csv
import numpy as np
from PIL import Image


def profile(path):
    rgb = np.asarray(Image.open(path).convert("RGB"), float)[:,1510:1790]
    skin = rgb[:,:,0]-rgb[:,:,2] > 0
    skin[480:] = (rgb[480:,:,0]-rgb[480:,:,1]) > 22
    skin[480:,:82] = False
    runs = np.logical_and.reduce([np.roll(skin,-i,axis=1) for i in range(9)])
    if not np.all(runs[245:555].any(axis=1)):
        raise ValueError("Inspect the silhouette against the terrain in "+path)
    return runs.argmax(axis=1)[245:555] + 1510


if __name__ == "__main__":
    xs = np.stack([profile(f) for f in ("target.png","original.jpg","game.jpg")],axis=1)
    with open("contour.csv","w",newline="") as output:
        rows = csv.writer(output)
        rows.writerow(["y","reference_x","before_x","after_x"])
        rows.writerows((i,*row) for i,row in enumerate(xs,245))
    for y0,y1 in [(245,300),(300,360),(360,420),(420,500),(500,555),(245,555)]:
        area = xs[y0-245:y1-245]
        print(y0,y1,np.round(abs(area[:,1:]-area[:,:1]).mean(axis=0),2))

    # Plot the measured runs over both unregistered cutouts. All display
    # scaling is identical. Coordinates and statistics stay at capture size.
    from subprocess import run
    cmd = ['magick']
    for index, name in enumerate(('original.jpg','game.jpg'),1):
        cmd += ['(', name, '-crop', '250x352+1490+222', '+repage', '-resize', '300%', '-fill','none']
        for col, colour in ((0,'#29f8ff'), (index,'#ffbd33')):
            points = ' '.join(f'{(x-1490)*3+1},{y*3+1}' for y,x in enumerate(xs[:,col],23))
            cmd += ['-stroke',colour,'-strokewidth','2','-draw','polyline '+points]
        cmd += [')']
    run(cmd + ['+append','-gravity','North','-background','#151b20','-splice','0x74',
               '-gravity','NorthWest','-font','Arial-Bold','-pointsize','23','-stroke','none','-fill','white',
               '-draw','text 35,44 "PREVIOUS" text 787,44 "UPDATED"',
               '-fill','#29f8ff','-draw','text 1090,44 "REFERENCE"',
               '-fill','#ffbd33','-draw','text 1320,44 "GODOT"',
               '-quality','97','contour.jpg'],check=True)
