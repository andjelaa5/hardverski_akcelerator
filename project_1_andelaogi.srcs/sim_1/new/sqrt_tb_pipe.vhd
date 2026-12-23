library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use std.textio.all;

entity sqrt_tb_pipe is
end sqrt_tb_pipe;

architecture Test of sqrt_tb_pipe is

    -- Podesi ove konstante prema svom projektu
    constant C_IN_BW    : integer := 15; -- Broj bita ulaza
    constant C_OUT_BW   : integer := 12; -- Broj bita izlaza
    constant C_OUT_FRAC : integer := 4; -- Broj bita za razlomljeni deo izlaza
    constant C_CLK_PERIOD : time := 10 ns;

    -- Signali za interfejs
    signal clk       : std_logic := '1';
    signal reset     : std_logic := '0';
    signal d_in      : std_logic_vector(C_IN_BW-1 downto 0) := (others => '0');
    signal valid_in  : std_logic := '0';
    signal d_out     : std_logic_vector(C_OUT_BW-1 downto 0);
    signal valid_out : std_logic;
    -- Ocekivana vrednost procitana iz fajla
    signal d_out_exp : std_logic_vector(C_OUT_BW-1 downto 0);
    -- Postaje true na kraju testa i zaustavlja takt
    signal sim_done  : boolean := false;

    -- Pretvara vektor bita u string nula i jedinica (za ispis u porukama)
    function bv_to_string(v : bit_vector) return string is
        variable s : string(1 to v'length);
        variable k : integer := 1;
    begin
        for i in v'range loop
            if v(i) = '1' then
                s(k) := '1';
            else
                s(k) := '0';
            end if;
            k := k + 1;
        end loop;
        return s;
    end function;

begin

    clk <= not clk after C_CLK_PERIOD/2 when not sim_done else clk;

    ---------------------------------------------------------------------------
    -- Testirana komponenta (pajplajnovana arhitektura)
    ---------------------------------------------------------------------------
    dut: entity work.sqrt(Behavioral_sqrt_pipelined)
        generic map (
            G_IN_BW    => C_IN_BW,
            G_OUT_BW   => C_OUT_BW,
            G_OUT_FRAC => C_OUT_FRAC
        )
        port map (
            clk       => clk,
            reset     => reset,
            d_in      => d_in,
            valid_in  => valid_in,
            d_out     => d_out,
            valid_out => valid_out
        );

    ---------------------------------------------------------------------------
    -- SLANJE: novi podatak u svakom taktu, bez cekanja na rezultat
    ---------------------------------------------------------------------------
    stim_proc: process
        file in_file  : text;
        variable v_in_line : line;
        variable v_in_vec  : bit_vector(C_IN_BW-1 downto 0);
    begin
        -- ne zaboravite da dodate fajlove kao Simulation Sources
        file_open(in_file, "sqrt_input_15_12_4.txt", read_mode);
        -- Inicijalni reset
        reset <= '1';
        wait for C_CLK_PERIOD*2;
        reset <= '0';
        wait for C_CLK_PERIOD;

        while not endfile(in_file) loop
            readline(in_file, v_in_line);
            read(v_in_line, v_in_vec);

            d_in     <= to_stdlogicvector(v_in_vec);
            valid_in <= '1';
            wait for C_CLK_PERIOD;
        end loop;
        valid_in <= '0';
        wait;
    end process;

    ---------------------------------------------------------------------------
    -- PROVERA: na svakoj ivici takta, ako je valid_out = '1', poredi se
    -- sledeca ocekivana vrednost; posle prvog rezultata valid_out mora biti
    -- '1' u svakom taktu dok ne stignu svi rezultati
    ---------------------------------------------------------------------------
    check_proc: process
        file ref_file : text;
        variable v_ref_line : line;
        variable v_ref_vec  : bit_vector(C_OUT_BW-1 downto 0);
        variable started    : boolean := false;
    begin
        file_open(ref_file, "sqrt_output_15_12_4.txt", read_mode);
        wait until reset = '0';

        while not endfile(ref_file) loop
            wait until rising_edge(clk);
            if valid_out = '1' then
                started := true;
                readline(ref_file, v_ref_line);
                read(v_ref_line, v_ref_vec);

                d_out_exp <= to_stdlogicvector(v_ref_vec);
                wait for 0 ns;
                assert (d_out = d_out_exp)
                    report "GRESKA: Dobijeno " & bv_to_string(to_bitvector(d_out)) &
                           ", ocekivano " & bv_to_string(v_ref_vec)
                    severity error;
            else
                assert not started
                    report "GRESKA: rezultat nije stigao u ovom taktu" severity error;
            end if;
        end loop;
        report "KRAJ testa korena" severity note;
        sim_done <= true;
        wait;
    end process;

end Test;
