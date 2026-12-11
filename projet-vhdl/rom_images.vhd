-- ============================================================================
-- rom_images.vhd
-- 10 MNIST-style images, 784 pixels each, stored as 8192 x 8 bits.
--
--   image_addr (13 bits) = image_id * 784 + pixel_addr
--   image 0 : addresses    0 ..  783
--   image 1 : addresses  784 .. 1567
--   ...
--   image 9 : addresses 7056 .. 7839
--   addresses 7840 .. 8191 are padding and read 0x00.
--
-- The content comes from the auto-generated package rom_images_pkg.vhd.
-- Latency: 1 clock cycle (registered output).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.rom_images_pkg.all;

entity rom_images is
  port (
    clk    : in  std_logic;
    addr   : in  std_logic_vector(12 downto 0);
    data_o : out std_logic_vector(7 downto 0)
  );
end entity rom_images;

architecture rtl of rom_images is

  -- Synthesis hint only.  Quartus may ignore it, but the initialized constant
  -- and the registered read are what actually enable M4K inference.
  attribute romstyle : string;
  signal data_reg : std_logic_vector(7 downto 0) := (others => '0');
  attribute romstyle of data_reg : signal is "M4K";

begin

  process (clk)
  begin
    if rising_edge(clk) then
      -- IMG_ROM_DEPTH = 8192 = 2**13, so every 13-bit address is in range.
      data_reg <= IMAGES(to_integer(unsigned(addr)));
    end if;
  end process;

  data_o <= data_reg;

end architecture rtl;
