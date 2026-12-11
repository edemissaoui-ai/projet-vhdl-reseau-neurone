# Mini-NPU MNIST sur FPGA

Mini-NPU VHDL à une couche entièrement connectée (784 entrées, 10 sorties) qui
classe une image MNIST par argmax. Le projet cible un FPGA Cyclone II
EP2C20F484C7, avec Quartus II 13.0 SP1 et ModelSim.

## Arborescence

```text
python/          scripts d'entraînement, export, vérification et génération ROM
model/            poids flottants entraînés (weights_float.npz)
data/MNIST/       données brutes locales, ignorées par Git
generated/        MIF, poids quantifiés, biais et résultats de référence
rtl/pkg/          packages VHDL écrits à la main
rtl/mem/          ROM et générateur d'adresses
rtl/compute/      multiplication, MAC, cœur neuronal et argmax
rtl/control/      automate de contrôle
rtl/top/          cœur supérieur et top-level
rtl_generated/    packages VHDL générés
tb/               testbench ROM
tb/generated/     références VHDL générées du testbench
sim/              script de compilation et simulation ModelSim
quartus/          projet Quartus (.qpf, .qsf, .sdc)
docs/             documentation et captures
```

## Exécution

Installer les dépendances Python :

```powershell
python -m pip install -r python/requirements.txt
```

Exécuter les étapes dans cet ordre :

1. `python python/train.py` entraîne le modèle et écrit `model/weights_float.npz`.
2. `python python/export.py` quantifie le modèle et produit les fichiers dans
   `generated/` ainsi que `rtl_generated/mnist_pkg.vhd`.
3. `python python/gen_rom_data.py` génère les packages ROM VHDL et les vecteurs
   golden du testbench à partir des données exportées.
4. `python python/verify.py` vérifie les MIF, poids, sommes, scores et argmax.
5. `cd sim && vsim -c -do run_modelsim.do` compile les sources VHDL en VHDL-93
   puis lance `tb_rom`.
6. Ouvrir `quartus/mini_npu.qpf` dans Quartus II 13.0 SP1, vérifier les
   affectations de broches dans le manuel de la carte, puis compiler le projet.

Les étapes complètes sont aussi disponibles avec `make all` ou, sous Windows,
`.\run_all.ps1`.

**Ne jamais éditer `rtl_generated/` ni `generated/` à la main.** Ces fichiers
sont produits par les scripts Python; modifier les entrées puis relancer
l'export et la génération ROM.
