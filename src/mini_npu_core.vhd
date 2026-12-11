library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.npu_pkg.all;
use work.bias_data_pkg.all;


entity mini_npu_core is
    port (
        clk, rst_n, start : in std_logic;
        image_id : in std_logic_vector(3 downto 0);
        digit_result : out std_logic_vector(3 downto 0);
        busy, done : out std_logic;
        scores_debug : out t_score;
        pixel_debug : out std_logic_vector(9 downto 0);
        mac_debug, bias_debug, clear_debug, compare_debug : out std_logic
    );
end mini_npu_core;

architecture rtl of mini_npu_core is
    signal image_sel : std_logic_vector(3 downto 0);
    signal pixel_addr : std_logic_vector(9 downto 0);
    signal image_base : unsigned(12 downto 0);
    signal pixel_etendu : std_logic_vector(12 downto 0);
    signal image_addr : std_logic_vector(12 downto 0);
    signal val_pix : std_logic_vector(7 downto 0);
    signal poids_pix : t_poids;
    signal score : t_score;
    signal acc_clear, mac_enable, bias_enable, compare_enable : std_logic;
    signal result_valid, busy_i, done_i, start_i : std_logic;
    signal digit_i : std_logic_vector(3 downto 0);
    signal digit_reg : std_logic_vector(3 downto 0);

    component controller_fsm
        port (
        clk            : in  std_logic;
        rst_n          : in  std_logic;
        start          : in  std_logic;
        image_id       : in  std_logic_vector(3 downto 0);
        image_sel      : out std_logic_vector(3 downto 0);
        pixel_addr     : out std_logic_vector(9 downto 0);
        acc_clear      : out std_logic;
        mac_enable     : out std_logic;
        bias_enable    : out std_logic;
        compare_enable : out std_logic;
        result_valid   : in  std_logic;
        busy           : out std_logic;
        done           : out std_logic
        );
    end component;

    component rom_images
        port (
        clk    : in  std_logic;
        addr   : in  std_logic_vector(12 downto 0);
        data_o : out std_logic_vector(7 downto 0)
        );
    end component;

    component rom_poids
        generic (
        BANK : natural range 0 to 9 := 0
        );
        port (
        clk    : in  std_logic;
        addr   : in  std_logic_vector(9 downto 0);
        data_o : out std_logic_vector(7 downto 0)
        );
    end component;

    component neural_core
        port(
        clk, rst_n, acc_clear, mac_enable : in std_logic;
        val_pix : in std_logic_vector(7 downto 0);
        poids_pix : in t_poids;
        score : out t_score;
        bias_enable : in std_logic;
        biais : in t_score
        );
    end component;

    component argmax
        port(
        clk, rst_n, compare_enable : in std_logic;
        score : in t_score;
        digit_result : out std_logic_vector(3 downto 0);
        result_valid : out std_logic
        );
    end component;

begin
    
    start_i <= '1' when start = '1' and busy_i = '0' and done_i = '0'
                    and unsigned(image_id) <= to_unsigned(9, 4) else '0';

    fsm : controller_fsm port map (
        clk => clk, rst_n => rst_n, start => start_i,
        image_id => image_id, image_sel => image_sel, pixel_addr => pixel_addr,
        acc_clear => acc_clear, mac_enable => mac_enable,
        bias_enable => bias_enable, compare_enable => compare_enable,
        result_valid => result_valid, busy => busy_i, done => done_i
    );

    
    with image_sel select
        image_base <= to_unsigned(0, 13) when "0000",
                      to_unsigned(784, 13) when "0001",
                      to_unsigned(1568, 13) when "0010",
                      to_unsigned(2352, 13) when "0011",
                      to_unsigned(3136, 13) when "0100",
                      to_unsigned(3920, 13) when "0101",
                      to_unsigned(4704, 13) when "0110",
                      to_unsigned(5488, 13) when "0111",
                      to_unsigned(6272, 13) when "1000",
                      to_unsigned(7056, 13) when "1001",
                      to_unsigned(0, 13) when others;
    pixel_etendu <= "000" & pixel_addr;
    image_addr <= std_logic_vector(image_base + unsigned(pixel_etendu));

    images : rom_images port map (
        clk => clk, addr => image_addr, data_o => val_pix
    );
    rom0 : rom_poids generic map (BANK => 0)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(0));
    rom1 : rom_poids generic map (BANK => 1)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(1));
    rom2 : rom_poids generic map (BANK => 2)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(2));
    rom3 : rom_poids generic map (BANK => 3)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(3));
    rom4 : rom_poids generic map (BANK => 4)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(4));
    rom5 : rom_poids generic map (BANK => 5)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(5));
    rom6 : rom_poids generic map (BANK => 6)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(6));
    rom7 : rom_poids generic map (BANK => 7)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(7));
    rom8 : rom_poids generic map (BANK => 8)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(8));
    rom9 : rom_poids generic map (BANK => 9)
        port map (clk => clk, addr => pixel_addr, data_o => poids_pix(9));

    calcul : neural_core port map (
        clk => clk, rst_n => rst_n, acc_clear => acc_clear,
        mac_enable => mac_enable, val_pix => val_pix, poids_pix => poids_pix,
        score => score, bias_enable => bias_enable, biais => BIAIS_DATA
    );
    comparaison : argmax port map (
        clk => clk, rst_n => rst_n, compare_enable => compare_enable,
        score => score, digit_result => digit_i, result_valid => result_valid
    );

    
    process(clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                digit_reg <= "0000";
            elsif result_valid = '1' then
                digit_reg <= digit_i;
            end if;
        end if;
    end process;
    digit_result <= digit_reg;
    busy <= busy_i;
    done <= done_i;
    scores_debug <= score;
    pixel_debug <= pixel_addr;
    mac_debug <= mac_enable;
    bias_debug <= bias_enable;
    clear_debug <= acc_clear;
    compare_debug <= compare_enable;
end rtl;
