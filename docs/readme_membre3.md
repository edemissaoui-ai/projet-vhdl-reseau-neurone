# Données pour le membre 3 : MAC, biais, argmax

## Fichiers fournis
- biases_int32.txt : 10 biais, un par ligne (b0..b9)
- mnist_pkg.vhd : constante BIASES (type bias_arr_t = array(0 to 9) of signed(31 downto 0))
- golden_results.txt : pour 10 images, sommes avant biais, scores après biais, argmax

## Formule
score[j] = SOMME_{i=0..783} pixel[i] * poids[j][i] + biais[j]
chiffre = indice du score maximal

## Formats
- pixel : 8 bits NON signé (0..255). Convertir avant le produit : signed('0' & pixel).
- poids : 8 bits SIGNÉ (-128..127).
- produit : signé (9 bits x 8 bits -> 17 bits suffisent).
- accumulateur : 32 bits SIGNÉ, un par neurone.
- biais : 32 bits SIGNÉ, ajouté UNE SEULE FOIS par neurone, après le pixel 783.
- Les 10 neurones partagent UNE SEULE échelle (sinon l'argmax est faux).
- Pire cas théorique : 784 x 255 x 128 = 25 585 920 (environ 25 bits) : pas de débordement en 32 bits.

## Argmax
- Comparaison SIGNÉE sur 32 bits.
- Égalité : l'indice le PLUS PETIT gagne (comme numpy.argmax).
- Sortie digit_result : 4 bits (0..9).

## Référence Python (à reproduire exactement)
sommes = W_int8 (10x784) @ pixels_uint8 (784)
scores = sommes + biais
chiffre = argmax(scores)

## Lecture de golden_results.txt
- sommes_avant_biais : à comparer à tes accumulateurs avant bias_enable.
- scores_apres_biais : à comparer après bias_enable.
Si les sommes sont justes mais pas les scores : problème de biais (ajouté 0 ou 2 fois).
Si tout est décalé : problème d'ordre des pixels ou de conversion signé/non signé.

## Tests suggérés
- 180 * (+3) = +540 ; 180 * (-2) = -360 ; pixel 255 ne doit jamais valoir -1.
- Simuler les 784 pixels de l'image 0 et comparer avec golden_results.txt.
- Valider les 10 images.