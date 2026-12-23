library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity div is
    generic (
        G_DIVIDEND_BW : natural := 41;   -- sirina deljenika
        G_DIVISOR_BW  : natural := 32;   -- sirina delioca
        G_QUOT_BW     : natural := 32    -- sirina kolicnika = broj iteracija
    );
    port (
        clk       : in  std_logic;
        reset     : in  std_logic;
        dividend  : in  std_logic_vector(G_DIVIDEND_BW-1 downto 0);
        divisor   : in  std_logic_vector(G_DIVISOR_BW-1 downto 0);
        valid_in  : in  std_logic;
        quotient  : out std_logic_vector(G_QUOT_BW-1 downto 0);
        valid_out : out std_logic
    );
end div;


architecture Behavioral_div_seq of div is
   
    function max(a, b : natural) return natural is
    begin
        if a > b then return a; else return b; end if;
    end function;
    constant C_RW : natural := max(G_DIVIDEND_BW, G_DIVISOR_BW + G_QUOT_BW);

    type state_t is (S_IDLE, S_CALC, S_DONE);
    signal state   : state_t := S_IDLE;
    signal r_reg   : unsigned(C_RW-1 downto 0) := (others => '0');      
    signal d_reg   : unsigned(C_RW-1 downto 0) := (others => '0');      
    signal q_reg   : unsigned(G_QUOT_BW-1 downto 0) := (others => '0');  
    signal cnt     : natural range 0 to G_QUOT_BW-1 := 0;               
    signal q_out_r : std_logic_vector(G_QUOT_BW-1 downto 0) := (others => '0');
begin
    process(clk)
        variable q_new : unsigned(G_QUOT_BW-1 downto 0);
    begin
        if rising_edge(clk) then
            if reset = '1' then
                state   <= S_IDLE;
                cnt     <= 0;
                q_out_r <= (others => '0');
            else
                case state is
                    when S_IDLE | S_DONE =>
                        if valid_in = '1' then
                            r_reg <= resize(unsigned(dividend), C_RW);             
                            d_reg <= shift_left(resize(unsigned(divisor), C_RW),
                                                G_QUOT_BW - 1);                   
                            q_reg <= (others => '0');
                            cnt   <= 0;
                            state <= S_CALC;
                        else
                            state <= S_IDLE;
                        end if;

                    when S_CALC =>
                        if r_reg >= d_reg then
                            r_reg <= r_reg - d_reg;
                            q_new := q_reg(G_QUOT_BW-2 downto 0) & '1';
                        else
                            q_new := q_reg(G_QUOT_BW-2 downto 0) & '0';
                        end if;
                        q_reg <= q_new;
                        d_reg <= shift_right(d_reg, 1);                            

                        if cnt = G_QUOT_BW - 1 then
                            q_out_r <= std_logic_vector(q_new);                     
                            state   <= S_DONE;
                        else
                            cnt <= cnt + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;

    quotient  <= q_out_r;
    valid_out <= '1' when state = S_DONE else '0';   
end Behavioral_div_seq;