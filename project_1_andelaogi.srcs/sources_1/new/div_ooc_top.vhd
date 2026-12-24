library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity div_ooc_seq is
    port (clk, reset, valid_in : in std_logic;
          dividend  : in  std_logic_vector(40 downto 0);
          divisor   : in  std_logic_vector(31 downto 0);
          quotient  : out std_logic_vector(31 downto 0);
          valid_out : out std_logic);
end div_ooc_seq;

architecture Structural of div_ooc_seq is
begin
    u : entity work.div(Behavioral_div_seq)
        generic map (G_DIVIDEND_BW => 41, G_DIVISOR_BW => 32, G_QUOT_BW => 32)
        port map (clk => clk, reset => reset, dividend => dividend, divisor => divisor,
                  valid_in => valid_in, quotient => quotient, valid_out => valid_out);
end Structural;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity div_ooc_pipe is
    port (clk, reset, valid_in : in std_logic;
          dividend  : in  std_logic_vector(40 downto 0);
          divisor   : in  std_logic_vector(31 downto 0);
          quotient  : out std_logic_vector(31 downto 0);
          valid_out : out std_logic);
end div_ooc_pipe;

architecture Structural of div_ooc_pipe is
begin
    u : entity work.div(Behavioral_div_pipelined)
        generic map (G_DIVIDEND_BW => 41, G_DIVISOR_BW => 32, G_QUOT_BW => 32)
        port map (clk => clk, reset => reset, dividend => dividend, divisor => divisor,
                  valid_in => valid_in, quotient => quotient, valid_out => valid_out);
end Structural;
