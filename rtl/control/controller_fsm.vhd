


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controller_fsm is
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
end entity controller_fsm;

architecture rtl of controller_fsm is

    
    
    
    type state_t is (S_IDLE, S_INIT, S_READ, S_MAC, S_NEXT, S_BIAS, S_ARGMAX, S_DONE);
    signal state      : state_t := S_IDLE;
    signal next_state : state_t;

    constant LAST_PIXEL : unsigned(9 downto 0) := to_unsigned(783, 10);
    signal addr_cnt     : unsigned(9 downto 0) := (others => '0');
    signal image_reg    : std_logic_vector(3 downto 0) := (others => '0');

begin

    
    
    
    p_state_reg : process (clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                state <= S_IDLE;
            else
                state <= next_state;
            end if;
        end if;
    end process p_state_reg;

    
    
    
    p_next_state : process (state, start, addr_cnt, result_valid)
    begin
        next_state <= state;                    
        case state is
            when S_IDLE =>
                if start = '1' then
                    next_state <= S_INIT;
                end if;
            when S_INIT =>
                next_state <= S_READ;
            when S_READ =>                      
                next_state <= S_MAC;
            when S_MAC =>                       
                next_state <= S_NEXT;
            when S_NEXT =>
                if addr_cnt = LAST_PIXEL then
                    next_state <= S_BIAS;       
                else
                    next_state <= S_READ;
                end if;
            when S_BIAS =>
                next_state <= S_ARGMAX;
            when S_ARGMAX =>
					 if result_valid = '1' then
                    next_state <= S_DONE;   
                end if;
            when S_DONE =>
                next_state <= S_IDLE;
        end case;
    end process p_next_state;

    
    
    
    p_counter : process (clk)
    begin
        if rising_edge(clk) then
            if rst_n = '0' then
                addr_cnt  <= (others => '0');
                image_reg <= (others => '0');
            else
                if state = S_IDLE and start = '1' then
                    image_reg <= image_id;      
                end if;

                if state = S_INIT then
                    addr_cnt <= (others => '0');
                elsif state = S_NEXT and addr_cnt /= LAST_PIXEL then
                    addr_cnt <= addr_cnt + 1;
                end if;
            end if;
        end if;
    end process p_counter;

    
    
    
    
    
    
    
    
    acc_clear      <= '1' when state = S_INIT   else '0';
    mac_enable     <= '1' when state = S_MAC    else '0';
    bias_enable    <= '1' when state = S_BIAS   else '0';
    compare_enable <= '1' when state = S_ARGMAX else '0';
    done           <= '1' when state = S_DONE   else '0';
    busy           <= '0' when (state = S_IDLE or state = S_DONE) else '1';

    pixel_addr <= std_logic_vector(addr_cnt);
    image_sel  <= image_reg;

end architecture rtl;