-- ============================================================================
-- rom_addr_gen.vhd
-- Address logic for the image ROM.
--
--   image_addr = image_id * 784 + pixel_addr
--   image_id is captured when load = '1' and then held (locked) by the FSM/top.
--   pixel_addr may change every cycle.
--
-- image_id_i is 4 bits but only 0..9 are accepted; values 10..15 load 0.
-- addr_valid is low for image_id > 9 or pixel_addr > 783.
--
-- This block is combinational for pixel_addr (image_addr follows it in the
-- same cycle) and registered for image_id.  The ROM samples image_addr on
-- rising_edge(clk); see README for the 1-cycle read protocol.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rom_addr_gen is
  port (
    clk        : in  std_logic;
    rst_n      : in  std_logic;
    load       : in  std_logic;
    image_id_i : in  std_logic_vector(3 downto 0);
    pixel_addr : in  std_logic_vector(9 downto 0);
    image_id_o : out std_logic_vector(3 downto 0);
    image_addr : out std_logic_vector(12 downto 0);
    addr_valid : out std_logic
  );
end entity rom_addr_gen;

architecture rtl of rom_addr_gen is

  signal image_id_reg : unsigned(3 downto 0) := (others => '0');
  signal addr_calc    : unsigned(12 downto 0);

begin

  -- Lock image_id at startup / at each image boundary.
  process (clk)
  begin
    if rising_edge(clk) then
      if rst_n = '0' then
        image_id_reg <= (others => '0');
      elsif load = '1' then
        if unsigned(image_id_i) <= 9 then
          image_id_reg <= unsigned(image_id_i);
        else
          image_id_reg <= (others => '0');
        end if;
      end if;
    end if;
  end process;

  -- image_id * 784 + pixel_addr.  784 = 512 + 256 + 16, but the constant
  -- multiply is small and Quartus implements it with shifts/adds.
  addr_calc <= resize(image_id_reg * to_unsigned(784, 11), 13)
               + resize(unsigned(pixel_addr), 13);

  image_id_o <= std_logic_vector(image_id_reg);
  image_addr <= std_logic_vector(addr_calc);

  addr_valid <= '1' when (image_id_reg <= 9 and unsigned(pixel_addr) <= 783)
                else '0';

end architecture rtl;
