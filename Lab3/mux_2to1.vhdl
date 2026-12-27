-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : mux_2to1.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : 32-bit 2-to-1 multiplexer.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

ENTITY mux_2to1 IS
    PORT(
        in0   : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit candidate value on mux input 0.
        in1   : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit candidate value on mux input 1.
        out_y : OUT STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit value copied from the selected mux input.
        sel   : IN STD_LOGIC -- 1-bit selector: 0 chooses in0; 1 chooses in1.
    );
END ENTITY;

ARCHITECTURE Behavioral OF mux_2to1 IS
BEGIN
    -- Pure routing: select an input immediately, without waiting for a clock.
    out_y <= in0 WHEN sel = '0' ELSE in1;
END Behavioral;
