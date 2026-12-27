-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
------------------------------------------------------------------------
-- University  : University of Alberta
-- Course      : ECE 410
-- Project     : Lab 3
-- File        : single_cycle_controller.vhdl
-- Authors     : Antonio Alejandro Andara Lara
-- Date        : 23-Oct-2025
------------------------------------------------------------------------
-- Description  : Single-cycle control unit for a simple RISC-V processor.
--                Decodes opcode, funct3, and funct7 fields to generate
--                ALU, memory, and register control signals.
------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY controller IS
    PORT (
        instr_opcode         : IN STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies load, store, arithmetic or branch.
        instr_funct3         : IN STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: selects an operation within the opcode family.
        instr_funct7_bit5    : IN STD_LOGIC; -- Instruction bit 30; the Part 1 ADD decoder requires 0.
        zero_flag            : IN STD_LOGIC; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
        alu_operand2_sel     : OUT STD_LOGIC; -- ALU second-input choice: 0=rs2 value, 1=extended immediate.
        writeback_mux_sel    : OUT STD_LOGIC; -- Value sent back to rd: 0=ALU result, 1=memory read value.
        data_memory_write_en : OUT STD_LOGIC; -- 1 permits SW to store rs2 data in RAM on the rising edge; 0 leaves RAM unchanged.
        register_write_en    : OUT STD_LOGIC; -- 1 writes the selected result into rd on the rising edge; x0 ignores writes.
        output_bus_en        : OUT STD_LOGIC; -- 1 exposes the result bus at out_data; 0 drives high impedance (Z).
        extend_ctrl          : OUT STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate format selector: 010=I, 011=U, 100=S, 101=B, 110=J.
        alu_op_select        : OUT STD_LOGIC_VECTOR(2 DOWNTO 0); -- ALU operation code: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
        pc_src               : OUT STD_LOGIC -- Next instruction choice: 0=PC+4, 1=PC+branch offset (taken BEQ).
    );
END controller;

ARCHITECTURE Behavioral OF controller IS

    -- Figure 2/prelab: this decoder supplies the mux selects and write enables on the arrows.
    -- For LW: ALU B=immediate, ALU=ADD, memory write=0, writeback=memory, register write=1.
    -- Control word:
    -- [9]   ALU operand source
    -- [8]   Writeback source
    -- [7]   Register write enable
    -- [6]   Memory write enable
    -- [5:3] Immediate format
    -- [2:0] ALU operation

    SIGNAL controls : STD_LOGIC_VECTOR(9 DOWNTO 0); -- Packed control bits for the decoded instruction; assignments below unpack them.

    -- Instruction opcodes
    CONSTANT OPCODE_LW  : STD_LOGIC_VECTOR(6 DOWNTO 0) := "0000011";
    CONSTANT OPCODE_SW  : STD_LOGIC_VECTOR(6 DOWNTO 0) := "0100011";
    CONSTANT OPCODE_ADD : STD_LOGIC_VECTOR(6 DOWNTO 0) := "0110011";
    CONSTANT OPCODE_BEQ : STD_LOGIC_VECTOR(6 DOWNTO 0) := "1100011";

    -- LW: address=rs1+imm, write memory data to rd. SW: same address, store rs2.
    -- ADD: write rs1+rs2 to rd. BEQ: subtract rs1-rs2 and write neither rd nor memory.
    -- Control words
    CONSTANT CTRL_LW  : STD_LOGIC_VECTOR(9 DOWNTO 0) := "1110010100";
    CONSTANT CTRL_SW  : STD_LOGIC_VECTOR(9 DOWNTO 0) := "1001100100";
    CONSTANT CTRL_ADD : STD_LOGIC_VECTOR(9 DOWNTO 0) := "0010011100";
    CONSTANT CTRL_BEQ : STD_LOGIC_VECTOR(9 DOWNTO 0) := "0000101101";
    CONSTANT CTRL_NOP : STD_LOGIC_VECTOR(9 DOWNTO 0) := "0000000000";

BEGIN

    output_bus_en <= '1';

    decode : PROCESS (instr_opcode, instr_funct3, instr_funct7_bit5)
    BEGIN
        -- Default disables register/memory writes for unsupported instructions; no latch.
        controls <= CTRL_NOP;

        CASE instr_opcode IS

            WHEN OPCODE_LW =>
                IF instr_funct3 = "010" THEN
                    controls <= CTRL_LW;
                END IF;

            WHEN OPCODE_SW =>
                IF instr_funct3 = "010" THEN
                    controls <= CTRL_SW;
                END IF;

            WHEN OPCODE_ADD =>
                IF instr_funct3 = "000"
                   AND instr_funct7_bit5 = '0' THEN
                    controls <= CTRL_ADD;
                END IF;

            WHEN OPCODE_BEQ =>
                IF instr_funct3 = "000" THEN
                    controls <= CTRL_BEQ;
                END IF;

            WHEN OTHERS =>
                NULL;

        END CASE;
    END PROCESS;

    -- Mux selects: ALU B is 0=rs2, 1=immediate; writeback is 0=ALU, 1=memory.
    -- Controller output assignments
    alu_operand2_sel     <= controls(9);
    writeback_mux_sel    <= controls(8);
    register_write_en    <= controls(7);
    data_memory_write_en <= controls(6);
    extend_ctrl          <= controls(5 DOWNTO 3);
    alu_op_select        <= controls(2 DOWNTO 0);

    -- BEQ uses subtraction: a zero result means equal; choose PC+offset instead of PC+4.
    -- Branch only when BEQ is detected and registers are equal
    pc_src <= '1' WHEN instr_opcode = OPCODE_BEQ
                       AND instr_funct3 = "000"
                       AND zero_flag = '1'
              ELSE '0';

END Behavioral;
