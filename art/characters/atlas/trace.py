"""Measure the visible clay contour at the same screen rows as the fixed reference."""
from pathlib import Path
import sys,csv
import numpy as np
from PIL import Image
here=Path(__file__).resolve().parent
root=here.parents[2]/'previews/characters/bellwether'
stage=Path(sys.argv[1])
grey=np.asarray(Image.open(stage/'plate.png').convert('RGBA'))[:,:,3].astype(int)
print('background',grey[5,0])
bg=grey[5,0]
with open(stage/'contours.csv','w') as fp:
 out=csv.writer(fp);out.writerow(['section','y','reference','clay','delta'])
 for view,offset in [('front',140),('oblique',785),('side',1460)]:
    errors=[]
    for row in csv.DictReader(open(root/'birch/fit/contours.csv')):
        if row['view']!=view:continue
        y,t=int(row['y']),int(row['reference'])
        x=np.flatnonzero(grey[y,offset:offset+255]>128)[0]+offset
        out.writerow([view,y,t,x,x-t]);errors.append([y,x-t])
    arr=np.array(errors)
    print(view, 'MAE',round(abs(arr[:,1]).mean(),2),'signed grouped offsets',[(int(g[0,0]),round(float(g[:,1].mean()),1)) for g in np.array_split(arr,len(arr)//12)])
