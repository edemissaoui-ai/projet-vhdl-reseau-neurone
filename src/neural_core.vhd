library ieee;
use work.npu_pkg.all;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity neural_core is
    port(
        clk, rst_n, acc_clear, mac_enable : in std_logic;
        val_pix : in std_logic_vector(7 downto 0);
        poids_pix : in t_poids;
        score : out t_score;
		  bias_enable : in std_logic;
		  biais : in t_score
    );
end neural_core;

architecture rtl of neural_core is

    component mac_unit
        port(
            clk, rst_n, acc_clear, mac_enable : in std_logic;
            val_pix : in std_logic_vector(7 downto 0);
            poids_pix : in std_logic_vector(7 downto 0);
            score : out signed(31 downto 0);
				bias_enable : in std_logic;
				biais : in signed(31 downto 0)
        );
    end component;

begin

mac0 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(0),
    score => score(0),
	 bias_enable => bias_enable,
	 biais => biais(0)
);
mac1 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(1),
    score => score(1),
	 bias_enable => bias_enable,
	 biais => biais(1)
);
mac2 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(2),
    score => score(2),
	 bias_enable => bias_enable,
	 biais => biais(2)
);
mac3 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(3),
    score => score(3),
	 bias_enable => bias_enable,
	 biais => biais(3)
);
mac4 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(4),
    score => score(4),
	 bias_enable => bias_enable,
	 biais => biais(4)
);
mac5 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(5),
    score => score(5),
	 bias_enable => bias_enable,
	 biais => biais(5)
);
mac6 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(6),
    score => score(6),
	 bias_enable => bias_enable,
	 biais => biais(6)
);
mac7 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(7),
    score => score(7),
	 bias_enable => bias_enable,
	 biais => biais(7)
);
mac8 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(8),
    score => score(8),
	 bias_enable => bias_enable,
	 biais => biais(8)
);
mac9 : mac_unit port map(
    clk => clk,
    rst_n => rst_n,
    acc_clear => acc_clear,
    mac_enable => mac_enable,
    val_pix => val_pix,
    poids_pix => poids_pix(9),
    score => score(9),
	 bias_enable => bias_enable,
	 biais => biais(9)
);

end rtl;