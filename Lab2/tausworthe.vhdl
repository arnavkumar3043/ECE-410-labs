
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tausworthe is
    generic (
        S1     : natural := 13; -- Left shift
        S2     : natural := 19; -- Right shift
        S3     : natural := 12; -- Left shift again
        C      : unsigned(31 downto 0) := x"FFFFFFFE"; -- bitwise AND mask
        SEED   : std_logic_vector(31 downto 0) := x"A5A51092" -- initial value (32-bit value loaded into register on reset)
    );
    port (
        clk    : in  std_logic; -- clock signal
        reset  : in  std_logic; -- reset signal
        q      : out std_logic_vector(31 downto 0) -- 32-bit output of the generator
    );
end tausworthe;

-- The architecture defines the internal implementation of the entity.
-- Signals are declared before BEGIN, while statements between BEGIN and
-- END Behavioral execute concurrently, not sequentially like C or Python.
-- Only statements within a process execute sequentially.
architecture Behavioral of tausworthe is

    signal state_reg  : unsigned(31 downto 0); -- current 32-bit value
    signal next_state : unsigned(31 downto 0); -- next value calculated by the generator

begin

    -- 32-bit register
    -- Synchronous reset: Reset happens only on a clock edge.
    -- Asynchronous reset: Reset happens immediately when asserted.

    -- Combinational Logic (Concurrent assignment)
    next_state <= SHIFT_RIGHT((SHIFT_LEFT(state_reg, s1) xor state_reg), S2) xor SHIFT_LEFT((state_reg and C), S3);

    -- Sequential Logic (async. clock reset)
    process(clk, reset)
    begin
        -- we have to calculate the next_state asynchronously and continuously

        if reset = '1' then
            state_reg <= unsigned(SEED);
        elsif rising_edge(clk) then
            state_reg <= next_state;
        end if;

    end process;

    -- Output current register value (Concurrent assignments: Define logic that continuously responds to changes in its inputs.)
    q <= std_logic_vector(state_reg);

end Behavioral;
