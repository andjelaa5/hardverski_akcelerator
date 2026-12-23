library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity sqrt is
    generic (
        G_IN_BW    : natural := 30;   
        G_OUT_BW   : natural := 23;  
        G_OUT_FRAC : natural := 8     
    );
    port (
        clk       : in  std_logic;
        reset     : in  std_logic;
        d_in      : in  std_logic_vector(G_IN_BW-1 downto 0);
        valid_in  : in  std_logic;
        d_out     : out std_logic_vector(G_OUT_BW-1 downto 0);
        valid_out : out std_logic
    );
end sqrt;

architecture Behavioral_sqrt_seq of sqrt is
    constant C_PAIRS : natural := (G_IN_BW + 1) / 2;          
    constant C_N : natural := C_PAIRS + G_OUT_FRAC;      --broj iteracija i sirina resenja
    constant C_XW     : natural := 2 * C_N;                
    constant C_RW     : natural := C_N + 2;                

    type state_t is (S_IDLE, S_CALC, S_DONE);
    signal state   : state_t := S_IDLE;
    signal x_reg   : unsigned(C_XW-1 downto 0) := (others => '0');  
    signal p_reg   : unsigned(C_N-1 downto 0) := (others => '0');  -- koren do sada
    signal r_reg   : unsigned(C_RW-1 downto 0) := (others => '0');  -- ostatak
    signal cnt     : natural range 0 to C_N-1 := 0;              
    signal d_out_r : std_logic_vector(G_OUT_BW-1 downto 0) := (others => '0');
begin
    process(clk)
        variable r_new : unsigned(C_RW downto 0);    
        variable test  : unsigned(C_RW downto 0);    
        variable p_new : unsigned(C_N-1 downto 0);
    begin
        if rising_edge(clk) then
            if reset = '1' then
                state   <= S_IDLE;
                cnt     <= 0;
                d_out_r <= (others => '0');
            else
                case state is
                    when S_IDLE | S_DONE =>
                        if valid_in = '1' then                           
                            x_reg <= shift_left(resize(unsigned(d_in), C_XW), 2 * G_OUT_FRAC);
                            p_reg <= (others => '0');
                            r_reg <= (others => '0');
                            cnt   <= 0;
                            state <= S_CALC;
                        else
                            state <= S_IDLE;
                        end if;

                    when S_CALC =>
                        r_new := r_reg(C_RW-2 downto 0) & x_reg(C_XW-1 downto C_XW-2);
                        test  := resize(p_reg & "01", C_RW + 1);
                        if r_new >= test then
                            r_reg <= resize(r_new - test, C_RW);
                            p_new := p_reg(C_N-2 downto 0) & '1';
                        else
                            r_reg <= resize(r_new, C_RW);
                            p_new := p_reg(C_N-2 downto 0) & '0';
                        end if;
                        p_reg <= p_new;
                        x_reg <= shift_left(x_reg, 2);

                        if cnt = C_N - 1 then
                            d_out_r <= std_logic_vector(resize(p_new, G_OUT_BW));  
                            state   <= S_DONE;
                        else
                            cnt <= cnt + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;
    d_out     <= d_out_r;
    valid_out <= '1' when state = S_DONE else '0';    
end Behavioral_sqrt_seq;

architecture Behavioral_sqrt_pipelined of sqrt is
    constant C_PAIRS : natural := (G_IN_BW + 1) / 2;
    constant C_N     : natural := C_PAIRS + G_OUT_FRAC;  
    constant C_XW    : natural := 2 * C_N;
    constant C_RW    : natural := C_N + 2;

    type x_arr_t is array (0 to C_N) of unsigned(C_XW-1 downto 0);
    type p_arr_t is array (0 to C_N) of unsigned(C_N-1 downto 0);
    type r_arr_t is array (0 to C_N) of unsigned(C_RW-1 downto 0);

    signal x_s : x_arr_t := (others => (others => '0'));  -- preostali biti ulaza
    signal p_s : p_arr_t := (others => (others => '0'));  -- koren do sada
    signal r_s : r_arr_t := (others => (others => '0'));  -- ostatak
    signal v_s : std_logic_vector(0 to C_N) := (others => '0');  -- valid uz podatak
begin
    -- Ulaz u prvi stepen: isto sto sekvencijalna verzija radi u S_IDLE
    x_s(0) <= shift_left(resize(unsigned(d_in), C_XW), 2 * G_OUT_FRAC);
    p_s(0) <= (others => '0');
    r_s(0) <= (others => '0');
    v_s(0) <= valid_in;

    -- C_N stepeni; svaki radi jednu iteraciju, isto kao S_CALC
    stages : for k in 1 to C_N generate
        process(clk)
            variable r_new : unsigned(C_RW downto 0);
            variable test  : unsigned(C_RW downto 0);
        begin
            if rising_edge(clk) then
                r_new := r_s(k-1)(C_RW-2 downto 0) & x_s(k-1)(C_XW-1 downto C_XW-2);
                test  := resize(p_s(k-1) & "01", C_RW + 1);
                if r_new >= test then
                    r_s(k) <= resize(r_new - test, C_RW);
                    p_s(k) <= p_s(k-1)(C_N-2 downto 0) & '1';
                else
                    r_s(k) <= resize(r_new, C_RW);
                    p_s(k) <= p_s(k-1)(C_N-2 downto 0) & '0';
                end if;
                x_s(k) <= shift_left(x_s(k-1), 2);
           
                if reset = '1' then
                    v_s(k) <= '0';
                else
                    v_s(k) <= v_s(k-1);
                end if;
            end if;
        end process;
    end generate;

    -- Izlaz poslednjeg stepena
    d_out     <= std_logic_vector(resize(p_s(C_N), G_OUT_BW));
    valid_out <= v_s(C_N);
end Behavioral_sqrt_pipelined;

