library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.npu_pkg.all;


entity top is
    port (
        clk : in std_logic;
        rst_n : in std_logic;
        start_button : in std_logic;
        switches : in std_logic_vector(3 downto 0);
        seg : out std_logic_vector(6 downto 0); 
        busy_led, done_led : out std_logic
    );
end top;

architecture rtl of top is
    
    constant DEBOUNCE_CYCLES : integer := 500000; 
    constant START_ACTIVE_LOW : boolean := true;
    constant SEG_ACTIVE_LOW : boolean := true;
    signal reset_1, reset_2 : std_logic := '0';
    signal bouton, bouton_1, bouton_2, bouton_stable, bouton_prec : std_logic;
    signal sw_1, sw_2 : std_logic_vector(3 downto 0);
    signal compteur : integer range 0 to DEBOUNCE_CYCLES-1;
    signal start_pulse, start_ok, busy_i, done_i, done_reg : std_logic;
    signal digit : std_logic_vector(3 downto 0);
    signal seg_bas : std_logic_vector(6 downto 0);
    signal scores_debug : t_score;
    signal pixel_debug : std_logic_vector(9 downto 0);
    signal mac_debug, bias_debug, clear_debug, compare_debug : std_logic;

    component mini_npu_core
        port (
        clk, rst_n, start : in std_logic;
        image_id : in std_logic_vector(3 downto 0);
        digit_result : out std_logic_vector(3 downto 0);
        busy, done : out std_logic;
        scores_debug : out t_score;
        pixel_debug : out std_logic_vector(9 downto 0);
        mac_debug, bias_debug, clear_debug, compare_debug : out std_logic
        );
    end component;

begin
    bouton <= not start_button when START_ACTIVE_LOW else start_button;

    
    process(clk)
    begin
        if rising_edge(clk) then
            reset_1 <= rst_n;
            reset_2 <= reset_1;
            if reset_2 = '0' then
                bouton_1 <= '0';
                bouton_2 <= '0';
                sw_1 <= (others => '0');
                sw_2 <= (others => '0');
            else
                bouton_1 <= bouton;
                bouton_2 <= bouton_1;
                sw_1 <= switches;
                sw_2 <= sw_1;
            end if;
        end if;
    end process;

    
    process(clk)
    begin
        if rising_edge(clk) then
            if reset_2 = '0' then
                compteur <= 0;
                bouton_stable <= '0';
                bouton_prec <= '0';
            else
                bouton_prec <= bouton_stable;
                if bouton_2 = bouton_stable then
                    compteur <= 0;
                elsif compteur = DEBOUNCE_CYCLES-1 then
                    bouton_stable <= bouton_2;
                    compteur <= 0;
                else
                    compteur <= compteur + 1;
                end if;
            end if;
        end if;
    end process;
    start_pulse <= bouton_stable and not bouton_prec;
    start_ok <= '1' when start_pulse = '1' and busy_i = '0' and done_i = '0'
                  and unsigned(sw_2) <= to_unsigned(9, 4) else '0';

    npu : mini_npu_core port map (
        clk => clk, rst_n => reset_2, start => start_ok, image_id => sw_2,
        digit_result => digit, busy => busy_i, done => done_i,
        scores_debug => scores_debug, pixel_debug => pixel_debug, mac_debug => mac_debug,
        bias_debug => bias_debug, clear_debug => clear_debug, compare_debug => compare_debug
    );

    
    process(clk)
    begin
        if rising_edge(clk) then
            if reset_2 = '0' or start_ok = '1' then
                done_reg <= '0';
            elsif done_i = '1' then
                done_reg <= '1';
            end if;
        end if;
    end process;
    busy_led <= busy_i;
    done_led <= done_reg;

    with digit select
        seg_bas <= "0000001" when "0000",
                   "1001111" when "0001",
                   "0010010" when "0010",
                   "0000110" when "0011",
                   "1001100" when "0100",
                   "0100100" when "0101",
                   "0100000" when "0110",
                   "0001111" when "0111",
                   "0000000" when "1000",
                   "0000100" when "1001",
                   "1111111" when others;
    seg <= seg_bas when SEG_ACTIVE_LOW else not seg_bas;
end rtl;
