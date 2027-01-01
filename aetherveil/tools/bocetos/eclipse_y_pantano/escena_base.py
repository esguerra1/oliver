"""Rutas y bibliotecas comunes de estos bocetos."""
import math
import os
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, '..', '..', '..'))
sys.path[:0] = [AQUI, RAIZ + '/tools/characters', RAIZ + '/tools/world', AQUI + '/../ekkarion']
import numpy as np  # noqa: E402,F401
from PIL import Image  # noqa: E402,F401

TAU, sin, cos = math.tau, math.sin, math.cos
