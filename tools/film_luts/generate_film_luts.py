"""Generates the film look LUTs of the photo pipeline (PipelineLook).

Each cube follows the CubeLUT contract: Apple Log codes in BT.2020 / D65 in,
display-referred sRGB codes out. The colors come from the spectral film
model of spectral_film_lut (MIT, https://github.com/JanLohse/spectral_film_lut):
negative stock -> print paper -> viewing, built from the manufacturers'
datasheets. It is a datasheet model, not a scan of real film.

Setup (Python 3.14; the package's GUI dependency is not needed):
    pip install "colour-science>=0.4.7" scipy matplotlib networkx imageio numba opencv-python
    pip install --no-deps spectral_film_lut==0.20.1

Usage:
    python tools/film_luts/generate_film_luts.py control.camera/Assets/Looks
"""

import sys
from pathlib import Path

import colour
import numpy as np
import spectral_film_lut as sfl
from scipy.ndimage import median_filter
from spectral_film_lut.core.utils import film_conversion
from spectral_film_lut.film_spectral import FilmSpectral

SIZE = 33

# name: (negative, print paper, scene white the film is exposed with).
# 6500 K renders the camera's white balance neutral. The tungsten stock gets
# a warmer scene white than it is balanced for, which leaves its cool cast
# (a taste value, to be tuned on a device)
LOOKS = {
    "portrait400": (sfl.KODAK_PORTRA_400, sfl.KODAK_PORTRA_ENDURA, 6500),
    "golden200": (sfl.KODAK_GOLD_200, sfl.KODAK_SUPRA_ENDURA, 6500),
    "max400": (sfl.KODAK_ULTRAMAX_400, sfl.KODAK_SUPRA_ENDURA, 6500),
    "vivid100": (sfl.KODAK_EKTAR_100, sfl.KODAK_SUPRA_ENDURA, 6500),
    "tungsten800": (sfl.KODAK_5219, sfl.KODAK_SUPRA_ENDURA, 5000),
    "verde400": (sfl.FUJI_SUPERIA_XTRA_400, sfl.FUJI_CA_SUPER_C, 6500),
}

BT2020_TO_XYZ = colour.RGB_COLOURSPACES["ITU-R BT.2020"].matrix_RGB_to_XYZ.astype(np.float32)

# The same constants as ColorMath.appleLogDecode
R0, C, BETA, GAMMA, DELTA = -0.05641088, 47.28711, 0.00964052, 0.08550479, 0.6933695
PT = C * (0.01 - R0) ** 2
# Apple Log code of 18% gray
GRAY_CODE = 0.4883


def apple_log_decode(code):
    code = np.clip(code, 0, 1)
    return np.where(code < PT, np.sqrt(code / C) + R0, np.exp2((code - DELTA) / GAMMA) - BETA)


def render(negative, paper, kelvin, codes):
    """Apple Log BT.2020 codes -> sRGB codes through the film model."""
    xyz = np.maximum(apple_log_decode(codes), 0).astype(np.float32) @ BT2020_TO_XYZ.T
    out = film_conversion(xyz, negative, paper, input_colorspace=None, exp_kelvin=kelvin,
                          output_gamut="Rec. 709", gamma_func="sRGB")
    return np.clip(out, 0, 1)


def trilinear(table, codes):
    """Samples table[b, g, r] the way CIColorCube does."""
    position = np.clip(codes, 0, 1) * (SIZE - 1)
    low = np.minimum(position.astype(int), SIZE - 2)
    f = position - low
    out = 0
    for db in (0, 1):
        for dg in (0, 1):
            for dr in (0, 1):
                weight = (np.where(dr, f[:, 0], 1 - f[:, 0]) * np.where(dg, f[:, 1], 1 - f[:, 1])
                          * np.where(db, f[:, 2], 1 - f[:, 2]))
                out = out + weight[:, None] * table[low[:, 2] + db, low[:, 1] + dg, low[:, 0] + dr]
    return out


def main(directory):
    # The model's spectral upsampling (the most accurate of its methods on
    # ColorChecker spectra) is not smooth on saturated blues. As in the
    # package's own LUT export, the model is sampled on a double grid and
    # median-filtered, so the kinks do not end up as banding
    fine = SIZE * 2 - 1
    axis = np.linspace(0, 1, fine, dtype=np.float32)
    # .cube order: red changes fastest, so the table is indexed [b, g, r]
    b, g, r = np.meshgrid(axis, axis, axis, indexing="ij")
    grid = np.stack([r, g, b], axis=-1)
    samples = np.random.default_rng(0).random((20000, 3), dtype=np.float32)

    for name, (negative_data, paper_data, kelvin) in LOOKS.items():
        negative, paper = FilmSpectral(negative_data), FilmSpectral(paper_data)
        table = render(negative, paper, kelvin, grid)
        table = np.stack([median_filter(table[..., c], size=3, mode="nearest") for c in range(3)], axis=-1)
        table = table[::2, ::2, ::2]

        lines = [f'TITLE "{name}"', f"LUT_3D_SIZE {SIZE}"]
        lines += ["%.5f %.5f %.5f" % tuple(rgb) for rgb in table.reshape(-1, 3)]
        (Path(directory) / f"{name}.cube").write_text("\n".join(lines) + "\n")

        # The cube against the raw model: the grid resolution plus the smoothing
        error = np.abs(trilinear(table, samples) - render(negative, paper, kelvin, samples[None])[0]) * 255
        gray = render(negative, paper, kelvin, np.full((1, 1, 3), GRAY_CODE, np.float32))[0, 0]
        print(f"{name}: cube vs model, of 255: mean {error.mean():.2f}, p99 {np.percentile(error, 99):.1f}; "
              f"18% gray -> {np.round(gray * 255).astype(int)}")


if __name__ == "__main__":
    main(sys.argv[1])
