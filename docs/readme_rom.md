# Données pour le membre 2 : ROM

## Fichiers fournis
- mnist_pkg.vhd : constantes W0_DATA..W9_DATA, IMAGES_DATA (version VHDL pur)
- w0.mif .. w9.mif : les mêmes poids (comparaison avec V2 / altsyncram)
- images.mif : les 10 images

## Organisation
ROM de poids : 10 banques de 784 mots x 8 bits, adresse = pixel_addr (0..783, 10 bits).
  Banque j = neurone du chiffre j. Les 10 banques lisent la MÊME adresse.
ROM d'images : 7840 mots x 8 bits, adresse 13 bits (0..7839).
  adresse = image_id * 784 + pixel_addr
  Exemples : (0,0) -> 0 ; (3,120) -> 2472 ; (9,783) -> 7839.

## Types dans le package (mnist_pkg)
- weight_rom_t : array (0 to 783) of std_logic_vector(7 downto 0)
- image_rom_t  : array (0 to 7839) of std_logic_vector(7 downto 0)

## Interprétation des valeurs
- POIDS : entiers SIGNÉS int8 en complément à deux (05 = +5, FD = -3, FF = -1, 80 = -128).
  La ROM ne convertit rien : elle sort les 8 bits tels quels.
- PIXELS : entiers NON signés 0..255 (FF = 255, pas -1).
- Ordre des pixels : ligne par ligne (pixel 0 = haut gauche, pixel 28 = ligne 1 colonne 0).

## Hors de tes ROM
Les 10 biais (int32) ne sont PAS dans les .mif : ils sont dans biases_int32.txt
et dans la constante BIASES du package. Ils vont au membre 3.

## Tests suggérés
- Première et dernière adresse de chaque image (0, 783, 784, 1567, ..., 7839).
- Lire w0_rom(k) et comparer avec la ligne k de w0.mif.
- Comparer ta ROM VHDL avec la ROM altsyncram de V2 aux mêmes adresses.

## À décider avec le membre 4
Latence de lecture (ROM synchrone : donnée disponible après le front où l'adresse est présentée).