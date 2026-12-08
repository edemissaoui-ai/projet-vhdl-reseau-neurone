library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.npu_pkg.all;

entity argmax is
    port(
	 clk, rst_n, compare_enable : in std_logic;
	 score : in t_score;
	 digit_result : out std_logic_vector(3 downto 0);
	 result_valid : out std_logic
    );
end argmax;

architecture rtl of argmax is
    signal i : integer range 0 to 9;
	 signal max_score : signed(31 downto 0);
	 signal max_indice : integer range 0 to 9;
	 signal fini : std_logic;

begin

process(clk)
begin
    if rising_edge(clk) then

        if rst_n = '0' then
            i <= 0;
            max_score <= (others => '0');
            max_indice <= 0;
            fini <= '0';

        elsif compare_enable = '0' then
            i <= 0;
            fini <= '0';

        elsif fini = '0' then

            if i = 0 then
                max_score <= score(0);
                max_indice <= 0;

            elsif score(i) > max_score then
                max_score <= score(i);
                max_indice <= i;

            end if;

            if i = 9 then
                fini <= '1';
            else
                i <= i + 1;
            end if;

        end if;

    end if;
end process;

result_valid <= fini;
with max_indice select
    digit_result <= "0000" when 0,
                    "0001" when 1,
                    "0010" when 2,
                    "0011" when 3,
                    "0100" when 4,
                    "0101" when 5,
                    "0110" when 6,
                    "0111" when 7,
                    "1000" when 8,
                    "1001" when 9,
                    "0000" when others;
						  
end rtl;