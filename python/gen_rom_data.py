import hashlib
import re
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parent.parent
GENERATED = ROOT / "generated"
RTL_GENERATED = ROOT / "rtl_generated"
TB_GENERATED = ROOT / "tb" / "generated"
PIXELS_PER_IMAGE = 784
IMAGE_COUNT = 10
WEIGHT_DEPTH = 1024
IMAGE_DEPTH = 8192


def fail(message):
    raise SystemExit(f"ERREUR: {message}")


def read_images_mif(path):
    addresses = []
    values = []
    pattern = re.compile(r"\s*(\d+)\s*:\s*([0-9A-Fa-f]+);")
    try:
        lines = path.read_text(encoding="ascii").splitlines()
    except OSError as exc:
        fail(f"impossible de lire {path}: {exc}")

    for line in lines:
        match = pattern.fullmatch(line)
        if match:
            address, value = int(match.group(1)), int(match.group(2), 16)
            if value > 255:
                fail(f"pixel hors plage uint8 à l'adresse {address}: {value}")
            addresses.append(address)
            values.append(value)

    expected_addresses = list(range(IMAGE_COUNT * PIXELS_PER_IMAGE))
    if addresses != expected_addresses:
        fail(
            f"{path} doit contenir exactement les adresses 0..7839 dans l'ordre "
            f"(trouvé {len(addresses)} entrées)"
        )
    return np.asarray(values, dtype=np.uint8).reshape(
        IMAGE_COUNT, PIXELS_PER_IMAGE
    )


def read_inputs():
    weights_path = GENERATED / "weights_int8.npy"
    images_path = GENERATED / "images.mif"
    try:
        weights = np.load(weights_path, allow_pickle=False)
    except (OSError, ValueError) as exc:
        fail(f"impossible de charger {weights_path}: {exc}")

    if weights.shape != (IMAGE_COUNT, PIXELS_PER_IMAGE):
        fail(f"forme invalide pour {weights_path}: {weights.shape}, attendu (10, 784)")
    if weights.dtype != np.int8:
        fail(f"type invalide pour {weights_path}: {weights.dtype}, attendu int8")
    if weights.min() < -128 or weights.max() > 127:
        fail(f"poids hors plage [-128, 127] dans {weights_path}")
    images = read_images_mif(images_path)
    if images.shape != (IMAGE_COUNT, PIXELS_PER_IMAGE):
        fail(f"forme invalide pour {images_path}: {images.shape}, attendu (10, 784)")
    if images.min() < 0 or images.max() > 255:
        fail(f"pixels hors plage [0, 255] dans {images_path}")
    return weights, images, weights_path, images_path


def source_header(weights_path, images_path):
    hashes = {
        weights_path.name: hashlib.sha256(weights_path.read_bytes()).hexdigest(),
        images_path.name: hashlib.sha256(images_path.read_bytes()).hexdigest(),
    }
    return [
        "-- AUTO-GENERATED - DO NOT EDIT",
        "-- Source: TRAINED MNIST (export.py)",
        *(f"-- SHA-256 {name}: {digest}" for name, digest in hashes.items()),
        "--",
    ]


def format_entries(values, start=0, per_line=12, indent="    "):
    entries = [
        f'{index} => x"{int(value) & 0xFF:02X}"'
        for index, value in enumerate(values, start=start)
    ]
    lines = [
        indent + ", ".join(entries[offset:offset + per_line])
        for offset in range(0, len(entries), per_line)
    ]
    return [
        line + ("," if index < len(lines) - 1 else "")
        for index, line in enumerate(lines)
    ]


def render_images_package(images, header):
    values = images.reshape(-1)
    entries = format_entries(values, per_line=12)
    entries[-1] += ","
    lines = [
        *header,
        "library ieee;",
        "use ieee.std_logic_1164.all;",
        "",
        "package rom_images_pkg is",
        "",
        "  constant IMG_COUNT          : natural := 10;",
        "  constant IMG_PIXELS_PER_IMG : natural := 784;",
        "  constant IMG_LOGICAL_DEPTH  : natural := 7840;",
        "  constant IMG_ROM_DEPTH      : natural := 8192;",
        "",
        "  type rom_images_t is array (0 to 8191) of std_logic_vector(7 downto 0);",
        "",
        "  constant IMAGES : rom_images_t := (",
        *entries,
        '    7840 to 8191 => x"00"',
        "  );",
        "",
        "end package rom_images_pkg;",
        "",
    ]
    return "\n".join(lines)


def render_weights_package(weights, header):
    lines = [
        *header,
        "library ieee;",
        "use ieee.std_logic_1164.all;",
        "",
        "package rom_weights_pkg is",
        "",
        "  constant W_COUNT      : natural := 10;",
        "  constant W_PIXELS     : natural := 784;",
        "  constant W_ROM_DEPTH  : natural := 1024;",
        "",
        "  type rom784_t is array (0 to 1023) of std_logic_vector(7 downto 0);",
        "  type weights_t is array (0 to 9) of rom784_t;",
        "",
        "  constant WEIGHTS : weights_t := (",
    ]
    for bank, values in enumerate(weights):
        lines.append(f"    {bank} => (")
        entries = format_entries(values, per_line=10, indent="      ")
        entries[-1] += ","
        lines.extend(entries)
        lines.append('      784 to 1023 => x"00"')
        lines.append("    )" + ("," if bank < IMAGE_COUNT - 1 else ""))
    lines.extend(["  );", "", "end package rom_weights_pkg;", ""])
    return "\n".join(lines)


def render_expected_package(weights, images, header):
    lines = [
        *header,
        "library ieee;",
        "use ieee.std_logic_1164.all;",
        "",
        "package tb_expected_pkg is",
        "",
        "  type exp_images_t is array (0 to 7839) of std_logic_vector(7 downto 0);",
        "  type exp_wbank_t  is array (0 to 783) of std_logic_vector(7 downto 0);",
        "  type exp_weights_t is array (0 to 9) of exp_wbank_t;",
        "",
        "  constant EXP_IMAGES : exp_images_t := (",
        *format_entries(images.reshape(-1), per_line=12),
        "  );",
        "",
        "  constant EXP_WEIGHTS : exp_weights_t := (",
    ]
    for bank, values in enumerate(weights):
        lines.append(f"    {bank} => (")
        lines.extend(format_entries(values, per_line=12, indent="      "))
        lines.append("    )" + ("," if bank < IMAGE_COUNT - 1 else ""))
    lines.extend(["  );", "", "end package tb_expected_pkg;", ""])
    return "\n".join(lines)


def read_indexed_values(text, constant_name, expected_count):
    try:
        body = text.split(f"constant {constant_name}", 1)[1].split(";", 1)[0]
    except IndexError:
        fail(f"constante {constant_name} absente du package généré")
    entries = re.findall(r"(?<!to )\b(\d+)\s*=>\s*x\"([0-9A-F]{2})\"", body)
    if len(entries) != expected_count:
        fail(
            f"{constant_name}: {len(entries)} éléments indexés, "
            f"{expected_count} attendus"
        )
    indexes = [int(index) for index, _ in entries]
    if indexes != list(range(expected_count)):
        fail(f"indices manquants ou désordonnés dans {constant_name}")
    return np.asarray([int(value, 16) for _, value in entries], dtype=np.uint8)


def read_weight_banks(text, expected_banks, expected_count, constant_name="WEIGHTS"):
    try:
        body = text.split(f"constant {constant_name}", 1)[1].split(";", 1)[0]
    except IndexError:
        fail(f"constante {constant_name} absente du package généré")
    banks = []
    current_bank = None
    current_lines = []
    for line in body.splitlines():
        bank_match = re.match(r"\s*(\d+)\s*=>\s*\(", line)
        if bank_match:
            if current_bank is not None:
                fail("déclaration de banques WEIGHTS imbriquée")
            current_bank = int(bank_match.group(1))
            current_lines = []
            continue
        if current_bank is not None and re.match(r"\s*\)(?:,)?\s*$", line):
            entries = re.findall(
                r"(?<!to )\b(\d+)\s*=>\s*x\"([0-9A-F]{2})\"",
                "\n".join(current_lines),
            )
            if len(entries) != expected_count:
                fail(
                    f"banque WEIGHTS {current_bank}: {len(entries)} éléments, "
                    f"{expected_count} attendus"
                )
            indexes = [int(index) for index, _ in entries]
            if indexes != list(range(expected_count)):
                fail(f"indices manquants ou désordonnés dans WEIGHTS {current_bank}")
            banks.append((current_bank, [int(value, 16) for _, value in entries]))
            current_bank = None
            continue
        if current_bank is not None:
            current_lines.append(line)
    if [bank for bank, _ in banks] != list(range(expected_banks)):
        fail(f"banques WEIGHTS incorrectes: {[bank for bank, _ in banks]}")
    return np.asarray([values for _, values in banks], dtype=np.uint8)


def signed_weights(values):
    return np.where(values > 127, values.astype(np.int16) - 256, values).astype(
        np.int64
    )


def load_biases():
    path = GENERATED / "biases_int32.txt"
    try:
        biases = [int(value) for value in path.read_text(encoding="ascii").split()]
    except (OSError, ValueError) as exc:
        fail(f"impossible de lire les biais {path}: {exc}")
    if len(biases) != IMAGE_COUNT:
        fail(f"{path} doit contenir 10 biais (trouvé {len(biases)})")
    if any(value < -(2**31) or value > 2**31 - 1 for value in biases):
        fail(f"biais hors plage int32 dans {path}")
    return np.asarray(biases, dtype=np.int64)


def load_golden():
    path = GENERATED / "golden_results.txt"
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        fail(f"impossible de lire {path}: {exc}")
    blocks = re.findall(
        r"(?ms)^image (\d+) \| vrai=(\d+)\s*(.*?)(?=^image \d+ \| vrai=|\Z)",
        text,
    )
    if len(blocks) != IMAGE_COUNT:
        fail(f"{path} doit contenir 10 résultats (trouvé {len(blocks)})")
    result = []
    for expected_index, (number, label, block) in enumerate(blocks):
        if int(number) != expected_index:
            fail(f"résultat golden hors ordre à l'image {expected_index}")
        sums = re.search(r"sommes_avant_biais = (\[.*?\])", block)
        scores = re.search(r"scores_apres_biais = (\[.*?\])", block)
        argmax = re.search(r"argmax = (\d+)", block)
        if not sums or not scores or not argmax:
            fail(f"résultat golden incomplet pour l'image {expected_index}")
        result.append(
            (
                int(label),
                [int(value) for value in sums.group(1)[1:-1].split(",")],
                [int(value) for value in scores.group(1)[1:-1].split(",")],
                int(argmax.group(1)),
            )
        )
    return result


def write_package(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="ascii", newline="\n") as output:
        output.write(content)


def verify_rom_against_golden(weights, images):
    images_path = RTL_GENERATED / "rom_images_pkg.vhd"
    weights_path = RTL_GENERATED / "rom_weights_pkg.vhd"
    expected_path = TB_GENERATED / "tb_expected_pkg.vhd"
    try:
        image_text = images_path.read_text(encoding="ascii")
        weight_text = weights_path.read_text(encoding="ascii")
        expected_text = expected_path.read_text(encoding="ascii")
    except OSError as exc:
        fail(f"impossible de relire les packages VHDL générés: {exc}")

    image_rom = read_indexed_values(image_text, "IMAGES", 7840)
    if not re.search(r"7840\s+to\s+8191\s*=>\s*x\"00\"", image_text):
        fail("padding de rom_images_pkg.vhd invalide (attendu 7840..8191 = 0)")
    weight_rom = read_weight_banks(weight_text, IMAGE_COUNT, PIXELS_PER_IMAGE)
    if not re.search(r"784\s+to\s+1023\s*=>\s*x\"00\"", weight_text):
        fail("padding de rom_weights_pkg.vhd invalide (attendu 784..1023 = 0)")
    expected_images = read_indexed_values(expected_text, "EXP_IMAGES", 7840)
    expected_weights = read_weight_banks(
        expected_text, IMAGE_COUNT, PIXELS_PER_IMAGE, "EXP_WEIGHTS"
    )

    input_images = images.reshape(-1)
    input_weights = weights.astype(np.int16) & 0xFF
    if not np.array_equal(image_rom, input_images):
        fail("IMAGES dans le package VHDL diffère de generated/images.mif")
    if not np.array_equal(weight_rom, input_weights):
        fail("WEIGHTS dans le package VHDL diffère de weights_int8.npy")
    if not np.array_equal(expected_images, input_images):
        fail("EXP_IMAGES diffère des images source")
    if not np.array_equal(expected_weights, input_weights):
        fail("EXP_WEIGHTS diffère des poids source")

    biases = load_biases()
    golden = load_golden()
    signed_rom_weights = signed_weights(weight_rom.reshape(IMAGE_COUNT, -1))
    rom_images = image_rom.reshape(IMAGE_COUNT, PIXELS_PER_IMAGE).astype(np.int64)
    sums_by_image = rom_images @ signed_rom_weights.T
    scores_by_image = sums_by_image + biases
    matches = 0
    for image_index in range(IMAGE_COUNT):
        label, expected_sums, expected_scores, expected_argmax = golden[image_index]
        sums = sums_by_image[image_index]
        scores = scores_by_image[image_index]
        argmax = int(np.argmax(scores))
        if (
            list(map(int, sums)) == expected_sums
            and list(map(int, scores)) == expected_scores
            and argmax == expected_argmax
        ):
            matches += 1
        else:
            fail(f"ROM VHDL != golden pour l'image {image_index}")
        if not 0 <= label <= 9:
            fail(f"label golden invalide pour l'image {image_index}: {label}")
    if matches != IMAGE_COUNT:
        fail(f"seulement {matches}/{IMAGE_COUNT} images correspondent au golden")
    print("OK : ROM VHDL == golden (10/10)")


def main():
    weights, images, weights_path, images_path = read_inputs()
    header = source_header(weights_path, images_path)
    write_package(
        RTL_GENERATED / "rom_images_pkg.vhd",
        render_images_package(images, header),
    )
    write_package(
        RTL_GENERATED / "rom_weights_pkg.vhd",
        render_weights_package(weights, header),
    )
    write_package(
        TB_GENERATED / "tb_expected_pkg.vhd",
        render_expected_package(weights, images, header),
    )
    verify_rom_against_golden(weights, images)


if __name__ == "__main__":
    main()
