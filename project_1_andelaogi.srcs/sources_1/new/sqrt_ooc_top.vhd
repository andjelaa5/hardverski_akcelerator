library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sqrt_ooc_seq is
    port (clk, reset, valid_in : in std_logic;
          d_in      : in  std_logic_vector(29 downto 0);
          d_out     : out std_logic_vector(22 downto 0);
          valid_out : out std_logic);
end sqrt_ooc_seq;

architecture Structural of sqrt_ooc_seq is
begin
    u : entity work.sqrt(Behavioral_sqrt_seq)
        generic map (G_IN_BW => 30, G_OUT_BW => 23, G_OUT_FRAC => 8)
        port map (clk => clk, reset => reset, d_in => d_in, valid_in => valid_in,
                  d_out => d_out, valid_out => valid_out);
end Structural;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sqrt_ooc_pipe is
    port (clk, reset, valid_in : in std_logic;
          d_in      : in  std_logic_vector(29 downto 0);
          d_out     : out std_logic_vector(22 downto 0);
          valid_out : out std_logic);
end sqrt_ooc_pipe;

architecture Structural of sqrt_ooc_pipe is
begin
    u : entity work.sqrt(Behavioral_sqrt_pipelined)
        generic map (G_IN_BW => 30, G_OUT_BW => 23, G_OUT_FRAC => 8)
        port map (clk => clk, reset => reset, d_in => d_in, valid_in => valid_in,
                  d_out => d_out, valid_out => valid_out);
end Structural;