
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity taus88 is
    port (
        clk   : in  std_logic; -- clk signal supplied to the generators
        reset : in  std_logic; -- reset signal supplied to the generators
        q     : out std_logic_vector(31 downto 0) -- output of the combined entity
    );
end taus88;

architecture Behavioral of taus88 is

    -- Outputs of the three Tausworthe generators
    signal q1, q2, q3 : std_logic_vector(31 downto 0);

begin

    -- Generator U1
    U1 : entity work.tausworthe
        generic map (
            S1   => 13,
            S2   => 19,
            S3   => 12,
            C    => x"FFFFFFFE",
            SEED => x"A5A51092"
        )
        port map (
            clk   => clk,
            reset => reset,
            q     => q1
        );

    -- Generator U2
    U2 : entity work.tausworthe
        generic map (
            S1   => 2,
            S2   => 25,
            S3   => 4,
            C    => x"FFFFFFF8",
            SEED => x"5A5A1092"
        )
        port map (
            clk   => clk,
            reset => reset,
            q     => q2
        );

    -- Generator U3
    U3 : entity work.tausworthe
        generic map (
            S1   => 3,
            S2   => 11,
            S3   => 17,
            C    => x"FFFFFFF0",
            SEED => x"C3C31092"
        )
        port map (
            clk   => clk,
            reset => reset,
            q     => q3
        );

    -- Combine the three 32-bit outputs
    q <= q1 xor q2 xor q3;

end Behavioral;
