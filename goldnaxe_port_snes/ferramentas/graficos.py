"""Converte os graficos do System 16B para os formatos do SNES e devolve os blocos a gravar na ROM.

  tiles   3bpp -> 4bpp (plano 3 = 0): 16384 x 32 bytes
  sprites quadros recortados em celulas 16x16 4bpp, gravadas aos pares (256 bytes: 2 metades de cima, 2 de baixo)
  texto   512 caracteres 3bpp -> 2bpp com o trio de pens escolhido em dados/texto_trios.json
"""
import json, os, struct, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI + '/../../tools')
from ga_dados import Rom, N_QUADROS

B_TILES, B_CEL, B_DIR, B_FONTE = 0xD4, 0xDC, 0xF3, 0xF4                  # primeiros bancos de cada bloco


def planos(px, n):
    """px (..., 8, 8) -> bytes SNES com n planos (2 ou 4)"""
    b = [np.packbits((px >> k & 1).astype(np.uint8), axis=-1)[..., 0] for k in range(n)]
    return np.concatenate([np.stack([b[k], b[k + 1]], -1).reshape(*px.shape[:-2], 16) for k in range(0, n, 2)], -1)


def tiles(T):
    # classe: bit 0 = tile todo transparente; bits 1-2 = uso do pen 0 (0 nenhum, 1 pouco, 2 muito)
    d = planos(T, 4); z = (T == 0).sum((1, 2))
    return d.tobytes(), ((z == 64) | np.where(z >= 10, 2, z > 0).astype(np.uint8) << 1).astype(np.uint8).tobytes()


def melhor_corte(m):
    """deslocamento (dx, dy) da grade 16x16 com menos celulas ocupadas"""
    I = np.pad(m, ((16, 31), (16, 31))); best = None
    for dy in range(16):
        for dx in range(16):
            s = I[dy:, dx:]; h, w = s.shape[0] // 16, s.shape[1] // 16
            oc = s[:h * 16, :w * 16].reshape(h, 16, w, 16).any((1, 3)); n = int(oc.sum())
            if best is None or n < best[0]: best = (n, dx, dy, oc)
    return best


def sprites(R):
    cel = bytearray(); reg = bytearray(b'\0\0'); idx = []; feitos = {}
    for n in range(N_QUADROS):
        _, end, h, p = R.quadro_info(n)
        if end in feitos: idx.append(feitos[end]); continue
        a = R.quadro(n); m = a > 0
        if not m.any(): feitos[end] = 0; idx.append(0); continue
        nc, dx, dy, oc = melhor_corte(m); P = np.pad(a, ((16, 31), (16, 31)))
        L = [(y * 16 + dy, x * 16 + dx) for y, x in zip(*np.nonzero(oc)) if x * 16 + dx < 256]; o = len(reg)                     # so um quadro (292 px) passa disso
        assert len(cel) % 256 == 0
        reg += struct.pack('<BBHHH', len(L), (len(L) + 1) // 2, a.shape[1], a.shape[0], len(cel) >> 8)
        # cada celula em 2 palavras: P = dx + 256*dy, Q = 256*dy - dx (o SNES so soma ou subtrai da base)
        assert max(max(x, y) for y, x in L) < 256
        for y, x in L: reg += struct.pack('<HH', (x - 16 + 256 * (y - 16)) & 0xFFFF, (16 - x + 256 * (y - 16)) & 0xFFFF)
        if len(L) & 1: L.append(None)
        for i in range(0, len(L), 2):
            q = np.zeros((16, 32), np.uint8)
            for j, c in enumerate(L[i:i + 2]):
                if c: q[:, 16 * j:16 * j + 16] = P[c[0]:c[0] + 16, c[1]:c[1] + 16]
            cel += planos(q.reshape(2, 8, 4, 8).transpose(0, 2, 1, 3), 4).tobytes()
        feitos[end] = o; idx.append(o)
    return bytes(cel), bytes(reg), struct.pack(f'<{len(idx)}H', *idx)


def texto(T):
    J = json.load(open(AQUI + '/../dados/texto_trios.json')); d = bytearray()
    for c in range(512): d += planos(np.array(J['pens'][c], np.uint8)[T[c]], 2).tobytes()
    vz = (T[:512] == 0).all((1, 2))
    trio = bytes(255 if vz[c] else J['trio'][c] for c in range(512))
    return bytes(d), trio, b''.join(bytes([2 * a, 2 * b, 2 * c, 0]) for a, b, c in J['trios'])


def gera():
    R = Rom(); T = R.s16.tiles; blocos = []; defs = {}
    t, vz = tiles(T); c, reg, idx = sprites(R); f, trio, trios = texto(T)
    blocos += [(B_TILES << 16, t), (B_CEL << 16, c)]
    assert len(reg) + 0x1000 < 0x10000 and len(c) <= (B_DIR - B_CEL) << 16
    blocos += [(B_DIR << 16, idx), (B_DIR << 16 | 0x1000, reg), (B_FONTE << 16, f), (B_FONTE << 16 | 0x2000, trio), (B_FONTE << 16 | 0x2200, trios), (B_FONTE << 16 | 0x4000, vz)]
    defs.update(BTILES=B_TILES, BCEL=B_CEL, SPRIDX=B_DIR << 16, SPRREG=B_DIR << 16 | 0x1000, FONTE=B_FONTE << 16, TRIOC=B_FONTE << 16 | 0x2000, TRIOS=B_FONTE << 16 | 0x2200, VAZIO=B_FONTE << 16 | 0x4000, NQUAD=N_QUADROS)
    print(f'graficos: tiles {len(t) >> 10} KB, celulas {len(c) >> 10} KB, registros {len(reg)} bytes')
    return blocos, defs
