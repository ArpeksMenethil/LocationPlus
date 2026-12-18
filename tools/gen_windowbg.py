#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генерирует Media/Art/window_bg.png — оригинальный фон окна настроек.

Тёмно-бронзовая поверхность: вертикальный градиент, мягкая подсветка сверху,
лёгкое зерно и виньетка. Собственная графика (не копируется из других аддонов).

Запуск: python3 tools/gen_windowbg.py
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Media", "Art", "window_bg.png")

SIZE = 512

def lerp(a, b, t):
    return a + (b - a) * t

def main():
    rng = np.random.default_rng(20261218)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float64)
    ny = yy / (SIZE - 1)          # 0 сверху .. 1 снизу
    nx = xx / (SIZE - 1)

    # Базовый вертикальный градиент: бронзово-коричневый сверху, почти чёрный снизу.
    top = np.array([0.180, 0.133, 0.086])    # ~#2e2216
    bottom = np.array([0.055, 0.040, 0.026]) # ~#0e0a07
    grad = top[None, None, :] * (1 - ny)[..., None] + bottom[None, None, :] * ny[..., None]

    # Мягкая бронзовая подсветка у верхнего центра (глубина).
    cx, cy = 0.5, 0.10
    d = np.sqrt((nx - cx) ** 2 + ((ny - cy) * 1.6) ** 2)
    glow = np.clip(1.0 - d / 0.85, 0.0, 1.0) ** 2
    glow_col = np.array([0.42, 0.30, 0.16])
    img = grad + glow[..., None] * glow_col[None, None, :] * 0.16

    # Лёгкое диагональное переплетение (текстура ткани/кожи), очень слабое.
    weave = (np.sin((nx * 220) + (ny * 220)) * 0.5 + 0.5) * (np.sin((nx * 220) - (ny * 220)) * 0.5 + 0.5)
    img += (weave[..., None] - 0.5) * 0.006

    # Зерно (слабое: под тёмными плашками детализация не видна, а PNG лучше сжимается).
    img += rng.normal(0.0, 0.006, img.shape)

    # Виньетка: затемнение краёв.
    vx = (nx - 0.5) * 2
    vy = (ny - 0.5) * 2
    vig = np.clip(1.0 - 0.30 * (vx ** 2 + vy ** 2) / 2, 0.0, 1.0)
    img *= vig[..., None]

    img = np.clip(img, 0.0, 1.0)
    arr = (img * 255).astype(np.uint8)
    Image.fromarray(arr, "RGB").save(OUT, "PNG", optimize=True)
    print("Записано:", OUT, arr.shape)

if __name__ == "__main__":
    main()