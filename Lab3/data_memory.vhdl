-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied memory template by Antonio Alejandro Andara Lara.
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY data_mem IS
 PORT (address, write_data : IN std_logic_vector(31 DOWNTO 0); -- address: 32-bit byte address, not a word index; word accesses must be multiples of four. write_data: 32-bit input value to save when writing is enabled.
        data : OUT std_logic_vector(31 DOWNTO 0); -- 32-bit value read out of this block.
        write_en, clock : IN std_logic); -- write_en: 1 permits a write on the rising edge; 0 preserves the stored value. clock: Timing input; rising edges commit enabled writes.
END;

ARCHITECTURE rtl OF data_mem IS
 -- 1 KiB of byte-addressed memory; each 32-bit word occupies four consecutive bytes.
 TYPE memory_data IS ARRAY(0 TO 1023) OF std_logic_vector(7 DOWNTO 0);
 SIGNAL RAM : memory_data := ( -- Stored bytes holding data (and instructions in the combined memories); SW updates four bytes.
 -- Initial constants are at 256/260; stores update the counter at 264. Other bytes start at zero.
-- BEGIN PROGRAM IMAGE
  256 => x"01", 257 => x"00", 258 => x"00", 259 => x"00", -- increment
  260 => x"05", 261 => x"00", 262 => x"00", 263 => x"00", -- limit
  OTHERS => (OTHERS=>'0')
-- END PROGRAM IMAGE
 );
 SIGNAL addr_int : integer := 0; -- Byte-array index of the selected 32-bit word.
BEGIN
 -- Use the word-address bits of the 1 KiB memory; the low two byte-offset bits are unused.
 -- This keeps reads within the array even while the ALU is doing non-memory arithmetic.
 addr_int <= to_integer(unsigned(address(9 DOWNTO 2))) * 4;
 -- Only a rising edge with write_en=1 stores a word; split it into little-endian bytes.
 PROCESS(clock)
 BEGIN
  IF rising_edge(clock) AND write_en='1' THEN
    RAM(addr_int)   <= write_data(7 DOWNTO 0);
    RAM(addr_int+1) <= write_data(15 DOWNTO 8);
    RAM(addr_int+2) <= write_data(23 DOWNTO 16);
    RAM(addr_int+3) <= write_data(31 DOWNTO 24);
  END IF;
 END PROCESS;
 -- Asynchronous little-endian read: the lowest address holds the least significant byte.
 data <= RAM(addr_int+3) & RAM(addr_int+2) & RAM(addr_int+1) & RAM(addr_int);
END;
