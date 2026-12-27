-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
----------------------------------------------------------------------------------
-- Company: Department of Electrical and Computer Engineering, University of Alberta
-- Engineer: Shyama Gandhi and Bruce Cockburn
-- Create Date: 10/29/2020 07:18:24 PM
-- Module Name: cpu - structural(datapath)
-- Description: CPU_LAB 3 - ECE 410 (2021)
-- Revision:
-- Revision 0.01 - File Created
-- Revision 2.01 - File Modified by Shyama Gandhi (November 2, 2021)
-- Revision 3.01 - File Modified by Antonio Andara (October 31, 2023)
-- Revision 4.01 - File Modified by Antonio Andara (October 28, 2024)
-- Additional Comments:
--*********************************************************************************
-- When the enable line is asserted, the output from the accumulator will be stored in the buffer.
-- The value stored in the output buffer will the output of this CPU.
-----------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

ENTITY tri_state_buffer IS
    PORT (
        output_en     : IN STD_LOGIC; -- 1 passes the input/result bus to the output; 0 disconnects it with Z.
        buffer_input  : IN STD_LOGIC_VECTOR(31 DOWNTO 0); -- 32-bit value to expose when output_en=1.
        buffer_output : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) -- Input value when enabled; otherwise high impedance (Z), with no storage.
    );
END tri_state_buffer;

ARCHITECTURE Behavioral OF tri_state_buffer IS
BEGIN

    -- No storage here: enabled output follows the input; disabled output is high impedance (Z).
    buffer_output <= buffer_input WHEN output_en = '1' ELSE (OTHERS => 'Z');

END Behavioral;
