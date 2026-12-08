library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac_unit is
    port (
        clk        : in std_logic;
        rst_n      : in std_logic;
        acc_clear  : in std_logic;
        mac_enable : in std_logic;
        val_pix    : in std_logic_vector(7 downto 0);
        poids_pix  : in std_logic_vector(7 downto 0);
        score      : out signed(31 downto 0);
		  bias_enable : in std_logic;
		  biais : in signed(31 downto 0)
    );
end mac_unit;

architecture rtl of mac_unit is

    component mul8
        port (
            val_pix   : in std_logic_vector(7 downto 0);
            poids_pix : in std_logic_vector(7 downto 0);
            prod      : out signed(15 downto 0)
        );
    end component;

    signal prod : signed(15 downto 0);
    signal prod_32 : signed(31 downto 0);
    signal acc : signed(31 downto 0);

begin
    m1 : mul8 port map (
        val_pix => val_pix,
        poids_pix => poids_pix,
        prod => prod
    );
	 prod_32(15 downto 0) <= prod;
    prod_32(31 downto 16) <= (others => prod(15));
    process(clk)
    begin
        if rising_edge(clk) then

            if rst_n = '0' then
                acc <= (others => '0');

            elsif acc_clear = '1' then
                acc <= (others => '0');
			   elsif bias_enable = '1' then
				    acc <= acc + biais;

            elsif mac_enable = '1' then
                acc <= acc + prod_32;

            end if;

        end if;
    end process;

    score <= acc;

end rtl;





