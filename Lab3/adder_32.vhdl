-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : adder_32.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description : 32-bit adder (basic version, no carry or overflow)
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY adder_32 IS
    PORT (
        op_a : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- First 32-bit value to add.
        op_b : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- Second 32-bit value to add.
        sum  : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- 32-bit sum; any carry beyond bit 31 is discarded.
    );
END ENTITY;

ARCHITECTURE Behavioral OF adder_32 IS
BEGIN

    -- Separate combinational adders let Part 1 form PC+4 and the branch target in parallel.
    sum <= STD_LOGIC_VECTOR(UNSIGNED(op_a) + UNSIGNED(op_b));

END Behavioral;
