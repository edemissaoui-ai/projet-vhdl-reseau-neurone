from pathlib import Path

import numpy as np, torchvision

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
MODEL_PATH = ROOT / "model" / "weights_float.npz"
OUT = ROOT / "generated"
RTL_GENERATED = ROOT / "rtl_generated"
OUT.mkdir(parents=True, exist_ok=True)
RTL_GENERATED.mkdir(parents=True, exist_ok=True)

# --- Données ---
te = torchvision.datasets.MNIST(str(DATA_DIR), train=False, download=True)
Xte = te.data.numpy().reshape(-1, 784).astype(np.uint8)
yte = te.targets.numpy()
d = np.load(MODEL_PATH); W, b = d["W"], d["b"]

# --- Quantification : UNE seule échelle pour les 10 neurones ---
s = np.abs(W).max() / 127.0
W_int = np.clip(np.round(W / s), -128, 127).astype(np.int8)
b_int = np.round(b * 255.0 / s).astype(np.int64)
assert W_int.shape == (10, 784)
assert W_int.min() >= -128 and W_int.max() <= 127
assert b_int.min() >= -2**31 and b_int.max() <= 2**31 - 1
b_int = b_int.astype(np.int32)

# --- Référence 100 % entière (ce que le FPGA doit reproduire) ---
def predict_int(img_u8, W8, b32):
    sums = W8.astype(np.int64) @ img_u8.astype(np.int64)   # 10 sommes avant biais
    scores = sums + b32.astype(np.int64)                    # 10 scores
    return sums, scores, int(np.argmax(scores))             # égalité -> plus petit indice

# --- Précision float vs quantifié sur les 10 000 images de test ---
pred_f = ((Xte / 255.0) @ W.T + b).argmax(1)
S = Xte.astype(np.int64) @ W_int.astype(np.int64).T + b_int.astype(np.int64)
pred_q = S.argmax(1)
acc_f, acc_q = (pred_f == yte).mean(), (pred_q == yte).mean()
ndiff = int((pred_f != pred_q).sum())
max_abs = int(np.abs(S).max())
print(f"s = {s:.8f}")
print(f"acc float = {acc_f*100:.2f}% | acc quantifié = {acc_q*100:.2f}% | images différentes = {ndiff}")
print(f"|score| max = {max_abs}  (limite int32 = {2**31-1})")
assert max_abs < 2**31

# --- Choix des 10 images de démo (jeu de TEST, une par chiffre, bien reconnue) ---
demo_idx = []
for dgt in range(10):
    cand = np.where((yte == dgt) & (pred_q == dgt))[0]
    top2 = np.sort(S[cand], axis=1)[:, -2:]
    margin = top2[:, 1] - top2[:, 0]            # écart entre 1er et 2e score
    demo_idx.append(int(cand[np.argmax(margin)]))
demo = Xte[demo_idx]                            # (10,784) uint8
assert demo.shape == (10, 784) and demo.min() >= 0 and demo.max() <= 255

# --- Fichiers ---
np.save(f"{OUT}/weights_int8.npy", W_int)
with open(f"{OUT}/biases_int32.txt", "w") as f:
    for j in range(10): f.write(f"{int(b_int[j])}\n")

def write_mif(path, data_u8):
    with open(path, "w") as f:
        f.write(f"WIDTH=8;\nDEPTH={len(data_u8)};\nADDRESS_RADIX=DEC;\nDATA_RADIX=HEX;\n")
        f.write("CONTENT BEGIN\n")
        for a, v in enumerate(data_u8): f.write(f"  {a} : {int(v) & 0xFF:02X};\n")
        f.write("END;\n")

for j in range(10):
    write_mif(f"{OUT}/w{j}.mif", W_int[j].astype(np.int16) & 0xFF)  # complément à deux
write_mif(f"{OUT}/images.mif", demo.reshape(-1))                     # 7840 octets

# --- Package VHDL (pour ROM en VHDL pur, membre 2) ---
def vhdl_arr(vals):
    items = [f'x"{int(v) & 0xFF:02X}"' for v in vals]
    lines = [", ".join(items[i:i+16]) for i in range(0, len(items), 16)]
    return "(\n    " + ",\n    ".join(lines) + ")"

with open(RTL_GENERATED / "mnist_pkg.vhd", "w") as f:
    f.write("library ieee;\nuse ieee.std_logic_1164.all;\nuse ieee.numeric_std.all;\n\n")
    f.write("package mnist_pkg is\n")
    f.write("  type weight_rom_t is array (0 to 783)  of std_logic_vector(7 downto 0);\n")
    f.write("  type image_rom_t  is array (0 to 7839) of std_logic_vector(7 downto 0);\n")
    f.write("  type bias_arr_t   is array (0 to 9)    of signed(31 downto 0);\n")
    for j in range(10):
        f.write(f"  constant W{j}_DATA : weight_rom_t := {vhdl_arr(W_int[j])};\n")
    f.write(f"  constant IMAGES_DATA : image_rom_t := {vhdl_arr(demo.reshape(-1))};\n")
    bl = ",\n    ".join(f"to_signed({int(v)}, 32)" for v in b_int)
    f.write(f"  constant BIASES : bias_arr_t := (\n    {bl});\n")
    f.write("end package mnist_pkg;\n")

# --- image_labels.txt et golden_results.txt ---
with open(f"{OUT}/image_labels.txt", "w") as fl, open(f"{OUT}/golden_results.txt", "w") as fg:
    fl.write("image_n | indice_test_MNIST | vrai | predit\n")
    fg.write(f"# s = {s:.8f} ; egalite des scores -> plus petit indice ; pixels uint8 bruts\n")
    for n in range(10):
        sums, scores, p = predict_int(demo[n], W_int, b_int)
        fl.write(f"{n} | {demo_idx[n]} | {int(yte[demo_idx[n]])} | {p}\n")
        fg.write(f"image {n} | vrai={int(yte[demo_idx[n]])}\n")
        fg.write(f"  sommes_avant_biais = {[int(x) for x in sums]}\n")
        fg.write(f"  scores_apres_biais = {[int(x) for x in scores]}\n")
        fg.write(f"  argmax = {p}\n")

with open(f"{OUT}/README.md", "w") as f:
    f.write(f"""# README membre 1
## Normalisation
Entraînement avec pixel/255 (float). FPGA : pixel brut uint8 0..255 (pas de division).
## Quantification
s = max|W|/127 = {s:.8f} (UNE échelle pour les 10 neurones)
W_int = clip(round(W/s), -128, 127) -> int8 ; b_int = round(b*255/s) -> int32
score_int = sum(pixel*W_int) + b_int ; argmax, égalité -> plus petit indice.
## Ordre des pixels
Ligne par ligne : pixel 0 = ligne 0 colonne 0, pixel 28 = ligne 1 colonne 0, ..., pixel 783.
## Fichiers
w0..w9.mif (784 x 8 bits, complément à deux : +5=05, -3=FD, -1=FF), images.mif (7840 octets,
image n à l'adresse n*784+pixel), mnist_pkg.vhd (mêmes données en VHDL), biases_int32.txt.
## Précision (test, 10000 images)
float = {acc_f*100:.2f}% ; quantifié = {acc_q*100:.2f}% ; images différentes = {ndiff}
""")
print("Export terminé -> dossier", OUT)