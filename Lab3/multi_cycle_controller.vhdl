-- University of Alberta | ECE 410 Lab 3
-- Student authors: Arnav and Jaskaran
-- Based on the supplied controller template by Antonio Alejandro Andara Lara.
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY multi_cycle_controller IS
    PORT (
        clock       : IN  STD_LOGIC; -- Timing input; rising edges commit enabled writes.
        reset       : IN  STD_LOGIC; -- 1 restarts the PC/FSM immediately; RAM and general registers are retained.
        op_code     : IN  STD_LOGIC_VECTOR(6 DOWNTO 0); -- Instruction bits [6:0]: identifies which instruction family to execute.
        funct3      : IN  STD_LOGIC_VECTOR(2 DOWNTO 0); -- Instruction bits [14:12]: operation detail (000=ADD/SUB/ADDI/BEQ, 111=AND here).
        funct7_bit5 : IN  STD_LOGIC; -- Instruction bit 30: distinguishes ADD (0) from SUB (1) for funct3=000.
        zero_flag   : IN  STD_LOGIC; -- 1 when the ALU result is zero; after SUB this means the operands were equal.
        output_en   : OUT STD_LOGIC; -- 1 passes the input/result bus to the output; 0 disconnects it with Z.
        adr_src     : OUT STD_LOGIC; -- Shared-memory address choice: 0=PC for fetch, 1=result bus for LW/SW.
        pc_write    : OUT STD_LOGIC; -- 1 lets PC take the result bus on the next rising edge; 0 holds PC.
        ir_write    : OUT STD_LOGIC; -- 1 saves a new instruction and its original PC on the rising edge; 0 holds both.
        mem_write   : OUT STD_LOGIC; -- 1 stores saved rs2 data at the selected RAM address on the rising edge.
        reg_write   : OUT STD_LOGIC; -- 1 writes the result bus into the instruction's rd register on the rising edge.
        result_src  : OUT STD_LOGIC_VECTOR(1 DOWNTO 0); -- Result-bus choice: 00=saved ALU value, 01=live ALU output, 10=saved memory data.
        imm_sel     : OUT STD_LOGIC_VECTOR(2 DOWNTO 0); -- Immediate-format code: 010=I (LW/ADDI), 100=S (SW), 101=B (BEQ).
        alu_src_a   : OUT STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU first-input choice: 00=saved instruction PC, 01=current PC, 10=saved rs1.
        alu_src_b   : OUT STD_LOGIC_VECTOR(1 DOWNTO 0); -- ALU second-input choice: 00=saved rs2, 01=extended immediate, 10=constant 4.
        alu_ctrl    : OUT STD_LOGIC_VECTOR(2 DOWNTO 0) -- ALU function selector: 001=AND, 010=OR, 011=XOR, 100=ADD, 101=SUB.
    );
END multi_cycle_controller;

ARCHITECTURE behavioral OF multi_cycle_controller IS
 -- Manual Figure 3 aliases: mem_address=MEM_ADR, mem_read=MEM_READ,
 -- mem_writeback=MEM_WB, mem_write=MEM_W; its ADD path is EXEC_R then ALU_WB here.
 -- LW: FETCH->DECODE->MEM_ADR->MEM_READ->MEM_WB. SW ends at MEM_W after MEM_ADR.
 -- Figure 4: each state's mux selects choose a route; write enables commit it on the edge.
 TYPE state_type IS (RESET_INIT, FETCH, DECODE, MEM_ADR, MEM_READ, MEM_WB,
                     MEM_W, EXEC_R, EXEC_I, ALU_WB, BRANCH, HALTED);
 SIGNAL current_state, next_state : state_type := RESET_INIT; -- current_state is the stored FSM step; next_state is the step to enter at the next edge.
 CONSTANT OP_LOAD   : std_logic_vector(6 DOWNTO 0) := "0000011";
 CONSTANT OP_STORE  : std_logic_vector(6 DOWNTO 0) := "0100011";
 CONSTANT OP_REG    : std_logic_vector(6 DOWNTO 0) := "0110011";
 CONSTANT OP_IMM    : std_logic_vector(6 DOWNTO 0) := "0010011";
 CONSTANT OP_BRANCH : std_logic_vector(6 DOWNTO 0) := "1100011";
 CONSTANT OP_HALT   : std_logic_vector(6 DOWNTO 0) := "0001011";
BEGIN
 -- State register: reset is asynchronous; normal state changes happen on rising edges.
 PROCESS(clock,reset)
 BEGIN
  IF reset='1' THEN current_state <= RESET_INIT;
  ELSIF rising_edge(clock) THEN current_state <= next_state;
  END IF;
 END PROCESS;

 -- Combinational control: recalculate outputs/next state whenever an input changes.
 PROCESS(current_state, op_code, funct3, funct7_bit5, zero_flag, reset)
 BEGIN
    output_en <= '0';
  -- Writes are off unless a state enables them; defaults also avoid inferred latches.
  -- Default ALU path is PC+4 with the live ALU result selected (used by FETCH).
  pc_write <= '0'; ir_write <= '0'; mem_write <= '0'; reg_write <= '0';
  adr_src <= '0'; result_src <= "01";
  alu_src_a <= "01"; alu_src_b <= "10"; alu_ctrl <= "100";
  imm_sel <= "000";
  -- Immediate formats: I for LW/ADDI, S for SW, B for BEQ.
  CASE op_code IS
   WHEN OP_LOAD | OP_IMM => imm_sel <= "010";
   WHEN OP_STORE => imm_sel <= "100";
   WHEN OP_BRANCH => imm_sel <= "101";
   WHEN OTHERS => NULL;
  END CASE;
  next_state <= current_state;

  CASE current_state IS
   -- Leave one setup cycle after reset, then begin fetching at PC=0.
   WHEN RESET_INIT => next_state <= FETCH;
   WHEN FETCH =>
    -- Capture the instruction and its PC; compute PC+4 with the shared ALU.
    ir_write <= '1'; pc_write <= '1'; next_state <= DECODE;
   WHEN DECODE =>
    -- Save PC_old+immediate in ALU_reg for a possible branch.
    alu_src_a <= "00"; alu_src_b <= "01";
    -- funct3 selects the supported operation; other decoded cases stop in HALTED.
    CASE op_code IS
     WHEN OP_LOAD | OP_STORE =>
      IF funct3="010" THEN next_state <= MEM_ADR;
      ELSE next_state <= HALTED; END IF;
     WHEN OP_REG =>
      IF funct3="000" OR (funct3="111" AND funct7_bit5='0') THEN
       next_state <= EXEC_R;
      ELSE next_state <= HALTED; END IF;
     WHEN OP_IMM =>
      IF funct3="000" THEN next_state <= EXEC_I;
      ELSE next_state <= HALTED; END IF;
     WHEN OP_BRANCH =>
      IF funct3="000" THEN next_state <= BRANCH;
      ELSE next_state <= HALTED; END IF;
     WHEN OP_HALT => next_state <= HALTED;
     WHEN OTHERS => next_state <= HALTED;
    END CASE;
   -- LW/SW: calculate rs1+signed offset and save the effective address in ALU_reg.
   WHEN MEM_ADR =>
    alu_src_a <= "10"; alu_src_b <= "01";
    IF op_code=OP_LOAD THEN next_state <= MEM_READ;
    ELSE next_state <= MEM_W; END IF;
   -- LW: address memory with ALU_reg; the read value enters data_reg on the edge.
   WHEN MEM_READ =>
    adr_src <= '1'; result_src <= "00"; next_state <= MEM_WB;
   -- LW: write the saved data_reg value into rd. Total: 5 instruction cycles.
   WHEN MEM_WB =>
    result_src <= "10"; reg_write <= '1'; next_state <= FETCH;
   -- SW: write saved rs2 to memory at ALU_reg. Total: 4 instruction cycles.
   WHEN MEM_W =>
    adr_src <= '1'; result_src <= "00"; mem_write <= '1'; next_state <= FETCH;
   -- R-type: A op B; funct3=111 selects AND, otherwise bit 30 selects SUB vs ADD.
   -- ALU codes: 001=AND, 100=ADD, 101=SUB.
   WHEN EXEC_R =>
    alu_src_a <= "10"; alu_src_b <= "00";
    IF funct3="111" THEN alu_ctrl <= "001";
    ELSIF funct7_bit5='1' THEN alu_ctrl <= "101";
    ELSE alu_ctrl <= "100"; END IF;
    next_state <= ALU_WB;
   -- ADDI: A+signed immediate, using the default ADD operation.
   WHEN EXEC_I =>
    alu_src_a <= "10"; alu_src_b <= "01"; next_state <= ALU_WB;
   -- ADD/SUB/AND/ADDI: write the saved ALU result to rd. Total: 4 cycles.
   WHEN ALU_WB =>
    result_src <= "00"; reg_write <= '1'; next_state <= FETCH;
   -- BEQ takes 3 cycles; if unequal, leave the PC+4 established during FETCH.
   -- Added BEQ path: DECODE saves PC_old+imm in ALU REG; BRANCH compares A-B.
   -- This reuses Figure 4's ALU over two cycles instead of Part 1's separate branch adder.
   WHEN BRANCH =>
    -- Compare A-B while PC receives the target saved in the previous cycle.
    -- Clocked registers sample old values: ALU_reg still holds the DECODE target at this edge.
    alu_src_a <= "10"; alu_src_b <= "00"; alu_ctrl <= "101";
    result_src <= "00"; pc_write <= zero_flag; next_state <= FETCH;
   -- Custom HALT (0x0000000B) stays here until reset; PC/IR/regfile/memory writes stay off.
   -- Temporary datapath registers still clock; HALT freezes architectural writes.
   WHEN HALTED =>
    next_state <= HALTED;
    output_en <= '1';
  END CASE;
  -- Reset may arrive during a store or writeback; suppress that edge's write.
  IF reset='1' THEN
   pc_write <= '0'; ir_write <= '0'; mem_write <= '0'; reg_write <= '0';
  END IF;
 END PROCESS;
END;
