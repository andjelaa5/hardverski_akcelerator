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

----------------------------------------------------------------------------------
-- Sekvencijalna realizacija
----------------------------------------------------------------------------------
architecture Behavioral_div_seq of div is
    -- sirina ostatka: mora da primi i deljenik i delilac pomeren za G_QUOT_BW-1 mesta
    function max(a, b : natural) return natural is
    begin
        if a > b then return a; else return b; end if;
    end function;
    constant C_RW : natural := max(G_DIVIDEND_BW, G_DIVISOR_BW + G_QUOT_BW);

    -- S_IDLE: ceka ulaz; S_CALC: G_QUOT_BW iteracija; S_DONE: rezultat je validan
    -- (valid_out = '1' tacno jedan takt). Iz S_DONE se novi ulaz prima odmah.
    type state_t is (S_IDLE, S_CALC, S_DONE);
    signal state   : state_t := S_IDLE;
    signal r_reg   : unsigned(C_RW-1 downto 0) := (others => '0');       -- ostatak
    signal d_reg   : unsigned(C_RW-1 downto 0) := (others => '0');       -- d * 2^k
    signal q_reg   : unsigned(G_QUOT_BW-1 downto 0) := (others => '0');  -- kolicnik do sada
    signal cnt     : natural range 0 to G_QUOT_BW-1 := 0;                -- brojac iteracija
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
                            r_reg <= resize(unsigned(dividend), C_RW);              -- R = n
                            d_reg <= shift_left(resize(unsigned(divisor), C_RW),
                                                G_QUOT_BW - 1);                     -- d * 2^(Q-1)
                            q_reg <= (others => '0');
                            cnt   <= 0;
                            state <= S_CALC;
                        else
                            state <= S_IDLE;
                        end if;

                    when S_CALC =>
                        -- jedna iteracija: poredjenje i oduzimanje (jedan oduzimac)
                        if r_reg >= d_reg then
                            r_reg <= r_reg - d_reg;
                            q_new := q_reg(G_QUOT_BW-2 downto 0) & '1';
                        else
                            q_new := q_reg(G_QUOT_BW-2 downto 0) & '0';
                        end if;
                        q_reg <= q_new;
                        d_reg <= shift_right(d_reg, 1);                             -- sledeci bit: d * 2^(k-1)

                        if cnt = G_QUOT_BW - 1 then
                            q_out_r <= std_logic_vector(q_new);                     -- poslednja iteracija
                            state   <= S_DONE;
                        else
                            cnt <= cnt + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;

    quotient  <= q_out_r;
    valid_out <= '1' when state = S_DONE else '0';    -- Moore izlaz
end Behavioral_div_seq;

----------------------------------------------------------------------------------
-- Pajplajnovana realizacija (raspetljana petlja)
----------------------------------------------------------------------------------
architecture Behavioral_div_pipelined of div is
    function max(a, b : natural) return natural is
    begin
        if a > b then return a; else return b; end if;
    end function;
    constant C_RW : natural := max(G_DIVIDEND_BW, G_DIVISOR_BW + G_QUOT_BW);

    type r_arr_t is array (0 to G_QUOT_BW) of unsigned(C_RW-1 downto 0);
    type d_arr_t is array (0 to G_QUOT_BW) of unsigned(G_DIVISOR_BW-1 downto 0);
    type q_arr_t is array (0 to G_QUOT_BW) of unsigned(G_QUOT_BW-1 downto 0);

    -- indeks 0: ulaz (kombinaciono), indeks s: registri posle s-te iteracije
    signal r_s : r_arr_t := (others => (others => '0'));   -- ostatak
    signal d_s : d_arr_t := (others => (others => '0'));   -- delilac (putuje uz podatak)
    signal q_s : q_arr_t := (others => (others => '0'));   -- kolicnik do sada
    signal v_s : std_logic_vector(0 to G_QUOT_BW) := (others => '0');
begin
    -- ulaz u prvi stepen
    r_s(0) <= resize(unsigned(dividend), C_RW);
    d_s(0) <= unsigned(divisor);
    q_s(0) <= (others => '0');
    v_s(0) <= valid_in;

    -- stepen s odredjuje bit k = G_QUOT_BW - s kolicnika (prvi stepen najvisi bit)
    stages : for s in 1 to G_QUOT_BW generate
        constant K : natural := G_QUOT_BW - s;
    begin
        process(clk)
            variable d_sh : unsigned(C_RW-1 downto 0);
        begin
            if rising_edge(clk) then
                -- podaci: bez reseta (manje logike); validnost: sa resetom
                d_sh := shift_left(resize(d_s(s-1), C_RW), K);   -- d * 2^k: konstantan pomeraj, samo zice
                if r_s(s-1) >= d_sh then
                    r_s(s) <= r_s(s-1) - d_sh;
                    q_s(s) <= q_s(s-1)(G_QUOT_BW-2 downto 0) & '1';
                else
                    r_s(s) <= r_s(s-1);
                    q_s(s) <= q_s(s-1)(G_QUOT_BW-2 downto 0) & '0';
                end if;
                d_s(s) <= d_s(s-1);

                if reset = '1' then
                    v_s(s) <= '0';
                else
                    v_s(s) <= v_s(s-1);
                end if;
            end if;
        end process;
    end generate;

    quotient  <= std_logic_vector(q_s(G_QUOT_BW));
    valid_out <= v_s(G_QUOT_BW);
end Behavioral_div_pipelined;
