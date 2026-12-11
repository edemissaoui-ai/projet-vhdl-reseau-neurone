from pathlib import Path

import numpy as np, torch, torchvision

torch.manual_seed(0)
np.random.seed(0)

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
MODEL_PATH = ROOT / "model" / "weights_float.npz"

#charger mnist
tr = torchvision.datasets.MNIST(str(DATA_DIR), train=True, download=True)
te = torchvision.datasets.MNIST(str(DATA_DIR), train=False, download=True)
Xtr = tr.data.numpy().reshape(-1, 784)      # (60000,784) uint8, ligne par ligne
ytr = tr.targets.numpy()
Xte = te.data.numpy().reshape(-1, 784)      # (10000,784) uint8
yte = te.targets.numpy()
print("shapes:", Xtr.shape, Xte.shape)

#training
Xtr_t = torch.from_numpy(Xtr).float() / 255.0
ytr_t = torch.from_numpy(ytr).long()
Xte_t = torch.from_numpy(Xte).float() / 255.0

model = torch.nn.Linear(784, 10)            # W (10,784), b (10)
loss_fn = torch.nn.CrossEntropyLoss()
opt = torch.optim.Adam(model.parameters(), lr=1e-3)

for epoch in range(10):
    perm = torch.randperm(60000)
    for i in range(0, 60000, 128):
        idx = perm[i:i+128]
        loss = loss_fn(model(Xtr_t[idx]), ytr_t[idx])
        opt.zero_grad(); loss.backward(); opt.step()
    with torch.no_grad():
        acc = (model(Xte_t).argmax(1).numpy() == yte).mean()
    print(f"epoch {epoch+1:2d}  loss={loss.item():.4f}  test_acc={acc*100:.2f}%")

W = model.weight.detach().numpy().astype(np.float64)   # (10,784)
b = model.bias.detach().numpy().astype(np.float64)     # (10,)
np.savez(MODEL_PATH, W=W, b=b)
print("Précision test float : %.2f%%" % (acc*100))