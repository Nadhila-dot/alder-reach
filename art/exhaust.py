"""Bake 16 turbulent volumes for the stack and cylinder drains (numpy, Pillow).
R is integrated extinction, GB describe the gradient toward incident light.
The game samples one tile per puff and relights it as the view changes.
"""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(2803)
side = 160
layers = 68
atlas = np.empty((side*4, side*4, 3), dtype=np.uint8)
z, y, x = np.ogrid[-1:1:complex(layers), -1:1:complex(side), -1:1:complex(side)]
x, y, z = (v.astype('f') for v in (x, y, z))


def noise(n):
    field = rng.standard_normal((n+1,)*3, dtype=np.float32)
    for axis, count in enumerate((side, side, layers)):
        t = np.arange(count, dtype='f')*n/count
        i = t.astype('i')
        t -= i
        t = t*t*(3-2*t)
        # Grow only the selected axis. Do the final interpolation in depth.
        a = np.moveaxis(field, 2-axis, -1)
        field = np.moveaxis(a[..., i]*(1-t)+a[..., i+1]*t, -1, 2-axis)
    return field


def puff():
    # Small eddies erode the larger folds on the surface of a rising puff.
    envelope = 1. - np.sqrt(x*x+y*y+z*z)
    density = envelope - .39
    for size, amplitude in [(3,.108),(6,.084),(12,.061),(24,.038),(48,.025),(76,.013)]:
        density += noise(size)*amplitude
    density = np.clip(density*3.4, 0, 1)*np.clip((envelope-.049)*4., 0, 1)
    transmittance = np.exp(-np.cumsum(density, axis=0)*.14)
    opacity = 1.-transmittance[-1]
    # Integrate normals over the visible part of the volume, including its
    # translucent boundary. Avoid edge fringes as the texture minifies.
    channels = [opacity]
    for axis, sign in [(2, -1), (1, 1)]:
        slope = (np.gradient(density, axis=axis)*transmittance).sum(axis=0)
        channels.append(.5+sign*.47*np.tanh(slope*1.28))
    return np.rint(np.stack(channels, axis=-1)*255).astype('uint8')


for j in range(4):
    for i in range(4):
        atlas[j*side:(j+1)*side, i*side:(i+1)*side] = puff()
Image.fromarray(atlas).save(Path('assets/rail/exhaust.png'))
