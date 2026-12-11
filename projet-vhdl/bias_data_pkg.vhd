library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.npu_pkg.all;
use work.mnist_pkg.all;

package bias_data_pkg is
    constant BIAIS_DATA : t_score := (
        BIASES(0), BIASES(1), BIASES(2), BIASES(3), BIASES(4),
        BIASES(5), BIASES(6), BIASES(7), BIASES(8), BIASES(9)
    );
end bias_data_pkg;
