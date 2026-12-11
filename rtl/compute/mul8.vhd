library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mul8 is
    port (
        val_pix  : in  std_logic_vector(7 downto 0);
        poids_pix : in  std_logic_vector(7 downto 0);
        prod   : out signed(15 downto 0)
    );
end entity;


architecture rtl of mul8 is

  type t is array (0 to 7) of signed(15 downto 0);
  signal p : t;
  signal pix_16 : signed(15 downto 0);
  signal a0, a1, a2, a3 : signed(15 downto 0);
  signal b0, b1 : signed(15 downto 0);
  
  begin
     pix_16 <= signed("00000000" & val_pix);
	  p(0) <= pix_16
        when poids_pix(0) = '1'
        else (others => '0');

     p(1) <= signed("0000000" & val_pix & '0')
        when poids_pix(1) = '1'
        else (others => '0');

     p(2) <= signed("000000" & val_pix & "00")
        when poids_pix(2) = '1'
        else (others => '0');

     p(3) <= signed("00000" & val_pix & "000")
        when poids_pix(3) = '1'
        else (others => '0');

     p(4) <= signed("0000" & val_pix & "0000")
        when poids_pix(4) = '1'
        else (others => '0');

     p(5) <= signed("000" & val_pix & "00000")
        when poids_pix(5) = '1'
        else (others => '0');

     p(6) <= signed("00" & val_pix & "000000")
        when poids_pix(6) = '1'
        else (others => '0');

     p(7) <= -signed('0' & val_pix & "0000000")
        when poids_pix(7) = '1'
        else (others => '0');
	  a0 <= p(0) + p(1);
	  a1 <= p(2) + p(3);
	  a2 <= p(4) + p(5);
	  a3 <= p(6) + p(7);
	  
	  b0 <= a0 + a1;
	  b1 <= a2 + a3;
	  
	  prod <= b0 + b1;
	  
end rtl;
		  
		  
		  
		  
		  
		  
		  
		  
		  