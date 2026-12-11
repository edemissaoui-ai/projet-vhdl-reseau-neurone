-- ============================================================================
-- rom_poids.vhd
-- One 8-bit weight bank: 784 valid int8 words, stored as 1024 x 8 bits.
-- Instantiate ten times with BANK = 0 .. 9; each instance is an independent
-- read port.  All instances normally receive the same pixel_addr.
--
--   data_o = WEIGHTS(BANK)(pixel_addr), int8 two's complement
--   pixel_addr 0 .. 783 valid, 784 .. 1023 read 0x00.
--
-- Latency: 1 clock cycle (registered output).
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.rom_weights_pkg.all;

entity rom_poids is
  generic (
    BANK : natural range 0 to 9 := 0
  );
  port (
    clk    : in  std_logic;
    addr   : in  std_logic_vector(9 downto 0);
    data_o : out std_logic_vector(7 downto 0)
  );
end entity rom_poids;

architecture rtl of rom_poids is

  -- Elaborated at synthesis time from the generic.  Only this bank is kept.
  constant ROM : rom784_t := WEIGHTS(BANK);

  attribute romstyle : string;
  signal data_reg : std_logic_vector(7 downto 0) := (others => '0');
  attribute romstyle of data_reg : signal is "M4K";

begin

  process (clk)
  begin
    if rising_edge(clk) then
      -- W_ROM_DEPTH = 1024 = 2**10, so every 10-bit address is in range.
      data_reg <= ROM(to_integer(unsigned(addr)));
    end if;
  end process;

  data_o <= data_reg;

end architecture rtl;
