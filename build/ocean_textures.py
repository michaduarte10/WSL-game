"""Optional art tools for the ocean shader. Requires NumPy, Pillow and SciPy.

Textures are committed, so neither the game nor the exporter needs these packages.
The channels store linear fields, not display colours.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter

ASSETS = Path(__file__).resolve().parents[1] / 'assets'
N = 1024
Y, X = np.indices((N, N), dtype='float32')
rng = np.random.default_rng(10849)


def normalized(z):
    return (z - z.mean()) / z.std()


def sample(field, y, x):
    return map_coordinates(field, [y, x], mode='grid-wrap', order=3)


def noise(n, aspect=1):
    w = max(round(n * aspect), 1)
    return normalized(sample(rng.standard_normal((n, w), dtype='float32'), Y * (n / N), X * (w / N)))


def fractal(start, falloff, aspect=1):
    z = np.zeros_like(X)
    weight = 1.0
    while start <= N:
        z += weight * noise(start, aspect)
        weight *= falloff
        start *= 2
    return normalized(z)


def save(name, *channels):
    out = np.stack(channels, axis=-1)
    Image.fromarray(np.rint(255 * np.clip(out, 0, 1)).astype('uint8')).save(ASSETS / name)


def breaker():
    # Curl a cloud of bubbles at multiple scales. The displaced coordinates
    # keep the borders tileable even for the longest wisps of whitewater.
    x = X.copy()
    y = Y.copy()
    for freq, amount in [(6, 39), (16, 11), (58, 3.9), (200, 1.2)]:
        n = noise(freq)
        dx, dy = [normalized(np.roll(n, 1, axis=a) - np.roll(n, -1, axis=a)) for a in (0, 1)]
        x += amount * sample(dx, y, x)
        y -= amount * sample(dy, y, x)
    billows = sample(fractal(8, .71), y, x)
    cloud = normalized(billows + .23 * fractal(36, .75))
    # Approximate sunlight from the right by comparing a volume to its
    # upstream occluders at diminishing scales.
    light = cloud * .2
    for radius in (1, 3, 10, 28):
        z = gaussian_filter(cloud, sigma=radius * .58, mode='wrap')
        obstruction = np.roll(z, (radius, -radius), axis=(0, 1))
        light += (z - obstruction) / radius ** .27
    veins = np.abs(sample(fractal(11, .65), y, x))
    lace = np.exp(-2.2 * veins) + .21 * np.exp(-np.abs(fractal(46, .71)) * 3)
    save('whitewater.png', .5 + cloud * .19, .5 + normalized(light) * .19, lace)


def ocean():
    # Spectral synthesis of two crossing ripple trains. Their slopes deliver
    # continuous normals for the sunset reflection without per-pixel FFTs.
    ky = np.fft.fftfreq(N)[:, None] * N
    kx = ky.T
    z = np.zeros_like(X)
    for angle, intensity in ((-.09, 1.0), (.22, .45), (-.55, .28)):
        u = np.cos(angle) * kx - np.sin(angle) * ky
        v = np.cos(angle) * ky + np.sin(angle) * kx
        f = np.hypot(u * 5, v)
        spectrum = (f * f + 225) ** -1.11 * np.exp(-(f / 410) ** 2)
        phase = np.fft.fft2(rng.standard_normal(X.shape)) * spectrum
        z += intensity * normalized(np.fft.ifft2(phase).real)
    bend = fractal(5, .47)
    height = sample(z, Y + 10 * bend, X + 14 * noise(7))
    slopes = [normalized(np.roll(height, -1, axis=a) - np.roll(height, 1, axis=a)) for a in (1, 0)]
    save('surface.png', .5 + .18 * slopes[0], .5 + .18 * slopes[1], .5 + .18 * normalized(height))


if __name__ == '__main__':
    ocean()
    breaker()
