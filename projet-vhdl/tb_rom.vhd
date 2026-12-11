-- ============================================================================
-- tb_rom.vhd
-- Main ROM testbench.
--
-- Checks:
--   * every one of the 7840 image addresses against an independent golden copy
--   * every one of the 783 valid pixels for all ten weight banks
--   * first/last address of each image (0..783, 784..1567, ... 7056..7839)
--   * image_id=3, pixel_addr=120 -> address 2472
--   * ten independent weight values for the same pixel_addr
--   * image 0 -> image 9 without mixing
--   * 0 -> 1 and 782 -> 783 transitions
--   * registered read: address stable before rising edge, data updated after
--     the edge, one full cycle of latency
--
-- Golden vectors come from tb/tb_expected_pkg.vhd, generated independently
-- from the same source data as the RTL packages.
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.tb_expected_pkg.all;

entity tb_rom is
end entity tb_rom;

architecture sim of tb_rom is

  constant CLK_PERIOD : time := 20 ns;

  signal clk      : std_logic := '0';
  signal sim_done : boolean := false;

  signal img_addr : std_logic_vector(12 downto 0) := (others => '0');
  signal img_data : std_logic_vector(7 downto 0);

  -- One independent address per weight bank.  The normal ROM traffic drives
  -- all ten with the same pixel_addr, but the independence test below gives
  -- each bank a different address to prove that the read ports do not alias.
  type waddr_t is array (0 to 9) of std_logic_vector(9 downto 0);
  signal w_addr : waddr_t := (others => (others => '0'));

  type wdata_t is array (0 to 9) of std_logic_vector(7 downto 0);
  signal w_data : wdata_t;

  procedure set_all_w (
    constant pixel    : in  integer;
    signal   waddr_bus : out waddr_t
  ) is
  begin
    for b in 0 to 9 loop
      waddr_bus(b) <= std_logic_vector(to_unsigned(pixel, 10));
    end loop;
  end procedure set_all_w;

  procedure check8 (
    constant msg      : in  string;
    constant a        : in  integer;
    constant expected : in  std_logic_vector(7 downto 0);
    actual            : in  std_logic_vector(7 downto 0);
    variable errs     : inout integer
  ) is
  begin
    if actual /= expected then
      if errs < 30 then
        report msg & " addr=" & integer'image(a) &
               " expected=" & integer'image(to_integer(unsigned(expected))) &
               " got=" & integer'image(to_integer(unsigned(actual)))
          severity error;
      end if;
      errs := errs + 1;
    end if;
  end procedure check8;

begin

  clock_gen : process
  begin
    while not sim_done loop
      clk <= '0';
      wait for CLK_PERIOD / 2;
      clk <= '1';
      wait for CLK_PERIOD / 2;
    end loop;
    clk <= '0';
    wait;
  end process clock_gen;

  dut_images : entity work.rom_images
    port map (
      clk    => clk,
      addr   => img_addr,
      data_o => img_data
    );

  dut_w0 : entity work.rom_poids generic map (BANK => 0)
    port map (clk => clk, addr => w_addr(0), data_o => w_data(0));
  dut_w1 : entity work.rom_poids generic map (BANK => 1)
    port map (clk => clk, addr => w_addr(1), data_o => w_data(1));
  dut_w2 : entity work.rom_poids generic map (BANK => 2)
    port map (clk => clk, addr => w_addr(2), data_o => w_data(2));
  dut_w3 : entity work.rom_poids generic map (BANK => 3)
    port map (clk => clk, addr => w_addr(3), data_o => w_data(3));
  dut_w4 : entity work.rom_poids generic map (BANK => 4)
    port map (clk => clk, addr => w_addr(4), data_o => w_data(4));
  dut_w5 : entity work.rom_poids generic map (BANK => 5)
    port map (clk => clk, addr => w_addr(5), data_o => w_data(5));
  dut_w6 : entity work.rom_poids generic map (BANK => 6)
    port map (clk => clk, addr => w_addr(6), data_o => w_data(6));
  dut_w7 : entity work.rom_poids generic map (BANK => 7)
    port map (clk => clk, addr => w_addr(7), data_o => w_data(7));
  dut_w8 : entity work.rom_poids generic map (BANK => 8)
    port map (clk => clk, addr => w_addr(8), data_o => w_data(8));
  dut_w9 : entity work.rom_poids generic map (BANK => 9)
    port map (clk => clk, addr => w_addr(9), data_o => w_data(9));

  stim : process

    type int10_t is array (0 to 9) of integer;
    variable errors      : integer := 0;
    variable pixel       : integer;
    variable first_addr  : integer;
    variable last_addr   : integer;
    variable vals        : int10_t;
    variable distinct    : integer;
    variable is_new      : boolean;
    variable v0          : integer;
    variable v9          : integer;

  begin
    wait for 3 ns;

    -- ------------------------------------------------------------------
    -- 1) Exhaustive image read and simultaneous 10-bank weight read.
    -- ------------------------------------------------------------------
    for a in 0 to 7839 loop
      pixel := a mod 784;

      img_addr <= std_logic_vector(to_unsigned(a, 13));
      set_all_w(pixel, w_addr);

      wait until rising_edge(clk);
      wait for 1 ns;

      check8("IMG", a, EXP_IMAGES(a), img_data, errors);
      for b in 0 to 9 loop
        check8("W" & integer'image(b), pixel,
               EXP_WEIGHTS(b)(pixel), w_data(b), errors);
      end loop;
    end loop;

    report "Exhaustive image sweep done: 7840 addresses" severity note;

    -- ------------------------------------------------------------------
    -- 2) Exhaustive weight-bank sweep at each valid pixel address.
    -- ------------------------------------------------------------------
    for p in 0 to 783 loop
      set_all_w(p, w_addr);
      wait until rising_edge(clk);
      wait for 1 ns;
      for b in 0 to 9 loop
        check8("WX" & integer'image(b), p,
               EXP_WEIGHTS(b)(p), w_data(b), errors);
      end loop;
    end loop;

    report "Exhaustive weight sweep done: 10 banks x 784 pixels" severity note;

    -- ------------------------------------------------------------------
    -- 3) First and last address of every image.
    -- ------------------------------------------------------------------
    for img in 0 to 9 loop
      first_addr := img * 784;
      last_addr  := first_addr + 783;

      img_addr <= std_logic_vector(to_unsigned(first_addr, 13));
      wait until rising_edge(clk);
      wait for 1 ns;
      check8("IMG_FIRST", first_addr, EXP_IMAGES(first_addr), img_data, errors);
      report "image " & integer'image(img) &
             " first addr=" & integer'image(first_addr) &
             " data=" & integer'image(to_integer(unsigned(img_data)))
        severity note;

      img_addr <= std_logic_vector(to_unsigned(last_addr, 13));
      wait until rising_edge(clk);
      wait for 1 ns;
      check8("IMG_LAST", last_addr, EXP_IMAGES(last_addr), img_data, errors);
      report "image " & integer'image(img) &
             " last  addr=" & integer'image(last_addr) &
             " data=" & integer'image(to_integer(unsigned(img_data)))
        severity note;
    end loop;

    -- ------------------------------------------------------------------
    -- 4) image_id = 3, pixel_addr = 120  ->  3*784 + 120 = 2472.
    -- ------------------------------------------------------------------
    img_addr <= std_logic_vector(to_unsigned(2472, 13));
    set_all_w(120, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("IMG_3_120", 2472, EXP_IMAGES(2472), img_data, errors);
    report "image_id=3 pixel_addr=120 -> addr=2472, pixel=" &
           integer'image(to_integer(unsigned(img_data)))
      severity note;

    -- ------------------------------------------------------------------
    -- 5) Ten distinct weight values for the same pixel_addr.
    -- ------------------------------------------------------------------
    for t in 0 to 2 loop
      if t = 0 then
        pixel := 0;
      elsif t = 1 then
        pixel := 120;
      else
        pixel := 783;
      end if;

      set_all_w(pixel, w_addr);
      wait until rising_edge(clk);
      wait for 1 ns;

      for b in 0 to 9 loop
        check8("WDIST" & integer'image(b), pixel,
               EXP_WEIGHTS(b)(pixel), w_data(b), errors);
        vals(b) := to_integer(unsigned(w_data(b)));
      end loop;

      distinct := 0;
      for b in 0 to 9 loop
        is_new := true;
        for k in 0 to b - 1 loop
          if vals(b) = vals(k) then
            is_new := false;
          end if;
        end loop;
        if is_new then
          distinct := distinct + 1;
        end if;
      end loop;

      report "pixel_addr=" & integer'image(pixel) &
             " : " & integer'image(distinct) & " distinct weight values"
        severity note;
      if distinct < 2 then
        report "Expected independent weight values across the 10 banks"
          severity error;
        errors := errors + 1;
      end if;
    end loop;

    -- ------------------------------------------------------------------
    -- 5b) Independent read ports: give every bank a different address.
    --     This proves that the ten banks are not a single time-multiplexed
    --     read port, even if Quartus later packs them into a wide ROM.
    -- ------------------------------------------------------------------
    for b in 0 to 9 loop
      pixel := (120 + b * 17) mod 784;
      w_addr(b) <= std_logic_vector(to_unsigned(pixel, 10));
    end loop;
    wait until rising_edge(clk);
    wait for 1 ns;
    for b in 0 to 9 loop
      pixel := (120 + b * 17) mod 784;
      check8("WINDEP" & integer'image(b), pixel,
             EXP_WEIGHTS(b)(pixel), w_data(b), errors);
    end loop;
    report "Independent weight-bank addresses checked" severity note;
    set_all_w(120, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;

    -- ------------------------------------------------------------------
    -- 6) Image 0 -> image 9 with no mixing.
    -- ------------------------------------------------------------------
    img_addr <= std_logic_vector(to_unsigned(0, 13));
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("IMG0_P0", 0, EXP_IMAGES(0), img_data, errors);
    v0 := to_integer(unsigned(img_data));

    img_addr <= std_logic_vector(to_unsigned(9 * 784, 13));
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("IMG9_P0", 9 * 784, EXP_IMAGES(9 * 784), img_data, errors);
    v9 := to_integer(unsigned(img_data));

    report "image0/pixel0=" & integer'image(v0) &
           "  image9/pixel0=" & integer'image(v9) severity note;

    -- ------------------------------------------------------------------
    -- 7) Transitions 0 -> 1 and 782 -> 783.
    -- ------------------------------------------------------------------
    img_addr <= std_logic_vector(to_unsigned(0, 13));
    set_all_w(0, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("TRANS_IMG_0", 0, EXP_IMAGES(0), img_data, errors);
    check8("TRANS_W_0", 0, EXP_WEIGHTS(0)(0), w_data(0), errors);

    img_addr <= std_logic_vector(to_unsigned(1, 13));
    set_all_w(1, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("TRANS_IMG_1", 1, EXP_IMAGES(1), img_data, errors);
    check8("TRANS_W_1", 1, EXP_WEIGHTS(0)(1), w_data(0), errors);
    report "transition 0 -> 1 checked" severity note;

    set_all_w(782, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("TRANS_W_782", 782, EXP_WEIGHTS(0)(782), w_data(0), errors);

    set_all_w(783, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("TRANS_W_783", 783, EXP_WEIGHTS(0)(783), w_data(0), errors);
    report "transition 782 -> 783 checked" severity note;

    -- ------------------------------------------------------------------
    -- 8) Registered read: one full cycle of latency.
    --    Put address 100 on the bus, let it be sampled, then change to 101
    --    and verify that data_o still holds address 100 before the next edge.
    -- ------------------------------------------------------------------
    img_addr <= std_logic_vector(to_unsigned(100, 13));
    set_all_w(100, w_addr);
    wait until rising_edge(clk);
    wait for 1 ns;
    check8("LAT_100", 100, EXP_IMAGES(100), img_data, errors);
    check8("LAT_W100", 100, EXP_WEIGHTS(0)(100), w_data(0), errors);

    img_addr <= std_logic_vector(to_unsigned(101, 13));
    set_all_w(101, w_addr);
    wait for 5 ns;  -- still before the next rising edge

    if img_data /= EXP_IMAGES(100) then
      report "LATENCY FAIL: image data changed before rising edge"
        severity error;
      errors := errors + 1;
    end if;
    if w_data(0) /= EXP_WEIGHTS(0)(100) then
      report "LATENCY FAIL: weight data changed before rising edge"
        severity error;
      errors := errors + 1;
    end if;

    wait until rising_edge(clk);
    wait for 1 ns;
    check8("LAT_101", 101, EXP_IMAGES(101), img_data, errors);
    check8("LAT_W101", 101, EXP_WEIGHTS(0)(101), w_data(0), errors);
    report "1-cycle registered read verified" severity note;

    -- ------------------------------------------------------------------
    -- Result
    -- ------------------------------------------------------------------
    if errors = 0 then
      report "TB_ROM: ALL TESTS PASSED (images + 10 weight banks)" severity note;
    else
      report "TB_ROM: FAIL with " & integer'image(errors) & " errors"
        severity failure;
    end if;

    sim_done <= true;
    wait;
  end process stim;

end architecture sim;
