-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : register_32.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description : 32-bit register.
--               On each rising clock edge, if 'write_en' is asserted,
--               the output is updated with the value of 'write_data'.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY register_32 IS
    PORT (
        clock      : IN STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        write_en   : IN STD_LOGIC; -- 1 permits a write on the rising edge; 0 preserves the stored value.
        write_data : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit input value to save when writing is enabled.
        data       : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- Stored 32-bit output; holds its value until an enabled rising edge.
    );
END ENTITY;
ARCHITECTURE behavioral OF register_32 IS

BEGIN

    -- With write_en=0, retain the old value; there is no reset input on these temporary registers.
    PROCESS (clock) IS
    BEGIN
        IF rising_edge(clock) AND write_en = '1' THEN
            data <= write_data;
        END IF;
    END PROCESS;

END behavioral;
