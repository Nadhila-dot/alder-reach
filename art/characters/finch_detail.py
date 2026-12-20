"""Bake signed skin detail in Finch's neutral UV2 frame from the portrait sheet.

Run with the supplied 2172 by 724 PNG. The sheet is only needed at bake time.
R is fine pore relief, G is local pigment contrast, B is a vertical lip ridge
signal. Discard colour, illumination and silhouettes. No feature projection
on moving lids, irises, eyebrows, nostrils, hair, mouth opening or teeth.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


def ramp(t):
    t = np.clip(t, 0, 1)
    return t*t*(3-2*t)


def bake(sheet):
    if sheet.size != (2172, 724):
        raise ValueError('Expected the three-view Finch portrait at original scale')
    lum = sheet.convert('L')
    # Measure the short wavelength variation relative to local irradiance.
    samples = [np.asarray(lum.filter(ImageFilter.GaussianBlur(r)), dtype=float)
               for r in (0, 1.6, 5)]
    v, u = np.mgrid[:512, :512] + .5
    x = (.5-u/512)*180
    y = (224-v)*180/512
    a = abs(x)
    sx = 378-2.46*x
    sy = 308-2.52*y+.044*x
    field = ramp((60-a)/15)*ramp((60-y)/15)*ramp((y+98)/13)
    # Guard bands are wider than the blur kernel.
    field *= ramp((np.hypot((a-33)/23, (y-8)/24)-1)*4)
    field *= ramp((np.hypot(x/21, (y+41)/10)-1)*3)
    field *= ramp((np.hypot(x/28, (y+67)/16)-1)*4)
    field *= ramp((44-a-.45*np.maximum(y, 0)-.56*np.maximum(-y-50, 0))/6)

    def sample(arr, x, y):
        i, j = x.astype(int), y.astype(int)
        dx, dy = x-i, y-j
        return ((1-dx)*((1-dy)*arr[j, i]+dy*arr[j+1, i])
                + dx*((1-dy)*arr[j, i+1]+dy*arr[j+1, i+1]))

    raw, mid, base = (sample(img, sx, sy) for img in samples)
    fine = field*(raw-mid)/np.maximum(mid, 55)
    pigment = field*(raw-base)/np.maximum(base, 65)
    # Sample narrow vertical flutes inside the lower vermilion only.
    u = 378-2.23*np.clip(x, -14, 14)
    v = 490-2.31*np.clip(y+70, -3, 3)
    ridges = sample(samples[0], u, v) - sample(samples[1], u, v)
    ridges *= ramp((15-a)/6)*ramp((4-abs(y+70))/2)
    packed = np.stack((fine*4, pigment*3, ridges*.019), axis=-1)
    return Image.fromarray(np.clip(np.rint(128+255*packed), 0, 255).astype('uint8'))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sheet', type=Path)
    output = Path(__file__).resolve().parents[2]/'assets/characters/finch_detail.png'
    with Image.open(parser.parse_args().sheet) as source:
        bake(source).save(output)
