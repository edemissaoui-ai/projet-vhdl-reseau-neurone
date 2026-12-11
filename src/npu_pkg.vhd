library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package npu_pkg is

    type t_poids is array (0 to 9) of std_logic_vector(7 downto 0);
    type t_score is array (0 to 9) of signed(31 downto 0);

end npu_pkg;