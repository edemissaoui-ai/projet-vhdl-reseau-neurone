# Livrable ROM — mini-NPU (VHDL pur)

Ce dossier contient **uniquement les fichiers d'entités nécessaires** à la
partie ROM du mini-NPU, conformément à la fiche de mission du membre 2.
Aucun `altsyncram` n'est instancié : les mémoires sont décrites en VHDL et
inférées par Quartus.

## Fichiers

```text
rtl/
  rom_images.vhd          ROM des 10 images (13 bits d'adresse)
  rom_images_pkg.vhd      Contenu généré (8192 x 8, 7840 mots utiles)
  rom_poids.vhd           Une banque de poids (générique BANK)
  rom_weights_pkg.vhd     Contenu généré (10 x 1024 x 8)
  rom_addr_gen.vhd        Calcul image_id*784 + pixel_addr

tb/
  tb_rom.vhd              Testbench de lecture des ROM
  tb_expected_pkg.vhd     Vecteurs d'or générés indépendamment

captures/
  sim_rom.log             Log de simulation (tous les tests passent)
  rom_timing.png          Chronogramme de la latence de 1 cycle
  quartus_resume.txt      Extrait du rapport Quartus (M4K, bits, Fmax)
```

Les fichiers `rom_images_pkg.vhd`, `rom_weights_pkg.vhd` et
`tb_expected_pkg.vhd` sont **générés automatiquement** par
`../scripts/gen_rom_data.py`. Ne pas les éditer à la main.

## Ports

### `rom_images`

| Port | Sens | Taille | Rôle |
|---|---|---|---|
| `clk` | in | 1 | Horloge |
| `addr` | in | 13 | `image_id * 784 + pixel_addr` |
| `data_o` | out | 8 | Pixel uint8 |

### `rom_poids`

| Port | Sens | Taille | Rôle |
|---|---|---|---|
| `clk` | in | 1 | Horloge |
| `addr` | in | 10 | `pixel_addr` (0..783) |
| `data_o` | out | 8 | Poids int8, complément à deux |

Générique : `BANK : natural range 0 to 9`.
Instancier dix fois, une par neurone :

```vhdl
u_w0 : entity work.rom_poids generic map (BANK => 0)
  port map (clk => clk, addr => pixel_addr, data_o => w0);
-- ... jusqu'à u_w9 / BANK => 9
```

### `rom_addr_gen`

| Port | Sens | Taille | Rôle |
|---|---|---|---|
| `clk` | in | 1 | Horloge |
| `rst_n` | in | 1 | Reset actif à 0 |
| `load` | in | 1 | Verrouille `image_id_i` |
| `image_id_i` | in | 4 | Image demandée (0..9) |
| `pixel_addr` | in | 10 | Pixel 0..783 |
| `image_id_o` | out | 4 | Image verrouillée |
| `image_addr` | out | 13 | Adresse ROM images |
| `addr_valid` | out | 1 | 0 si image > 9 ou pixel > 783 |

## Latence : 1 cycle

1. `addr` stable **avant** le front montant ;
2. au front, la ROM échantillonne l'adresse ;
3. `data_o` est valide **après** le front, pour tout le cycle suivant.

Le MAC doit donc consommer `data_o` au cycle qui suit la présentation de
l'adresse. Une impulsion MAC ne doit jamais utiliser le poids du pixel
précédent. Chronogramme : `captures/rom_timing.png`.

## Ordre de compilation ModelSim

```text
rtl/rom_images_pkg.vhd
rtl/rom_weights_pkg.vhd
rtl/rom_images.vhd
rtl/rom_poids.vhd
rtl/rom_addr_gen.vhd
tb/tb_expected_pkg.vhd
tb/tb_rom.vhd
```

```powershell
vlib work
vmap work work
vcom -93 rtl\rom_images_pkg.vhd rtl\rom_weights_pkg.vhd `
         rtl\rom_images.vhd rtl\rom_poids.vhd rtl\rom_addr_gen.vhd `
         tb\tb_expected_pkg.vhd tb\tb_rom.vhd
vsim -c -do "run -all; quit -f" work.tb_rom
```

## Tests validés

- [x] Première et dernière adresse des 10 images ;
- [x] `image_id=3`, `pixel_addr=120` → adresse 2472, donnée 158 ;
- [x] 10 poids distincts pour un même `pixel_addr` (0, 120, 783) ;
- [x] Passage image 0 → image 9 sans mélange ;
- [x] Lecture synchrone et latence 1 cycle ;
- [x] Transitions 0→1 et 782→783 ;
- [x] Balayage exhaustif des 7840 adresses images et des 10 × 784 poids ;
- [x] Adresses différentes imposées aux 10 banques (indépendance).

Résultat : `TB_ROM: ALL TESTS PASSED (images + 10 weight banks)`.

## Synthèse Quartus II 13.0 SP1

Cible : **EP2C20F484C7**, horloge 50 MHz.

| Ressource | Utilisé |
|---|---:|
| M4K | **36 / 52** |
| Bits mémoire | **147 456 / 239 616** |
| Éléments logiques | **90** |
| Registres | **49** |
| Multiplieurs | **0 / 52** |
| Fmax | **127,52 MHz** |

Les ROM sont conservées (aucune n'est supprimée par l'optimiseur).
Détail dans `captures/quartus_resume.txt`.

## Données

Le contenu actuel est un jeu de **démonstration** déterministe, pas un
modèle MNIST entraîné. Pour mettre les vrais poids :

```powershell
cd ..
python scripts\gen_rom_data.py --data-dir data --generic-init
```

Formats attendus : images `(10,784)` uint8, poids `(10,784)` int8,
biais `(10,)` int32. Le générateur écrit dans le projet racine
(`../rtl` et `../tb`). Pour rafraîchir cet instantané, recopier ensuite
`rom_images_pkg.vhd`, `rom_weights_pkg.vhd` et `tb_expected_pkg.vhd` ici,
puis relancer la simulation.

> Ce dossier est un instantané prêt à remettre. La source de vérité reste
> le projet complet à la racine (`rtl/`, `tb/`, `quartus/`, `docs/`).
