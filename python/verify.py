import re, ast
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "generated"

def read_mif(path):
    v = [int(m.group(2), 16) for l in path.open()
         if (m := re.match(r'\s*(\d+)\s*:\s*([0-9A-Fa-f]+);', l))]
    return np.array([x - 256 if x > 127 else x for x in v], dtype=np.int64)

W = np.stack([read_mif(OUT / f"w{j}.mif") for j in range(10)])          # (10,784) signé
img_raw = np.array([int(m.group(2), 16) for l in (OUT / "images.mif").open()
                    if (m := re.match(r'\s*(\d+)\s*:\s*([0-9A-Fa-f]+);', l))], dtype=np.int64)
imgs = img_raw.reshape(10, 784)                                        # non signé 0..255
b = np.array([int(x) for x in (OUT / "biases_int32.txt").read_text().split()], dtype=np.int64)

assert W.shape == (10, 784) and W.min() >= -128 and W.max() <= 127
assert np.array_equal(W, np.load(OUT / "weights_int8.npy").astype(np.int64))
assert imgs.min() >= 0 and imgs.max() <= 255 and len(b) == 10

gold = (OUT / "golden_results.txt").read_text().split("image ")[1:]
ok = 0
for n, blk in enumerate(gold):
    sums = ast.literal_eval(re.search(r"sommes_avant_biais = (\[.*?\])", blk).group(1))
    scores = ast.literal_eval(re.search(r"scores_apres_biais = (\[.*?\])", blk).group(1))
    am = int(re.search(r"argmax = (\d+)", blk).group(1))
    s2 = W @ imgs[n]; sc2 = s2 + b
    assert list(s2) == sums and list(sc2) == scores and int(np.argmax(sc2)) == am
    ok += 1
print(f"OK : {ok}/10 images identiques (sommes, scores, argmax)")
print("Adresse image 3, pixel 120 =", 3 * 784 + 120, "(attendu 2472)")