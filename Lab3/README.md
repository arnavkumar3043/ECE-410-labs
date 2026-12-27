# Lab 3: RISC-V Processor Implementations

This project implements 32-bit RISC-V-style datapaths in structural VHDL. The work explores two processor organizations: a single-cycle design with parallel data movement and a multi-cycle design that reuses hardware across an instruction FSM.

## Supported Operations

| Instruction family | Examples | Supported behavior |
|---|---|---|
| Loads | `LW` | Read a 32-bit word from memory |
| Stores | `SW` | Write a 32-bit word to memory |
| Register arithmetic | `ADD`, `SUB`, `AND` | 32-bit register-to-register operations |
| Immediate arithmetic | `ADDI` | Signed 12-bit immediate added to a register |
| Branch | `BEQ` | Branch if two registers are equal |
| Halt | Custom `0x0000000B` | Stop updates and enable the multi-cycle result output |

The ALU supports AND, OR, XOR, ADD, and SUB. The multi-cycle controller uses AND, ADD, and SUB for its test programs; the other ALU operations remain available as reusable hardware.

## Architecture Summary

### Single-Cycle CPU

[`single_cycle_riscv.vhd`](single_cycle_riscv.vhd) combines the datapath and controller:

```text
Instruction -> Decode fields -> Controller
                                  |
PC -> Instruction memory -> Register file -> ALU -> Memory/write-back
  \-------- PC+4 or branch target ------------------------/
```

[`single_cycle_datapath.vhdl`](single_cycle_datapath.vhdl) contains the datapath. It fetches an instruction, decodes source/destination fields, reconstructs an immediate, selects ALU operands, accesses memory, writes the register file, and updates the PC.

Because this is a single-cycle design:

- Fetch and execute complete through combinational routing between clocked register updates.
- The PC updates on every rising clock edge.
- Register and memory writes occur on the same edge when enabled.
- The top-level output is exposed through a tri-state buffer.

### Multi-Cycle CPU

[`multi_cycle_riscv.vhdl`](multi_cycle_riscv.vhdl) combines [`multi_cycle_datapath.vhdl`](multi_cycle_datapath.vhdl) with [`multi_cycle_controller.vhdl`](multi_cycle_controller.vhdl).

The controller is an FSM. It spreads an instruction across several clock cycles:

```text
RESET_INIT -> FETCH -> DECODE
                         |
                         +-- LW/SW -> MEM_ADR -> MEM_READ -> MEM_WB
                         |                         \-> MEM_W
                         +-- ADD/SUB/AND -> EXEC_R -> ALU_WB
                         +-- ADDI -> EXEC_I -> ALU_WB
                         +-- BEQ -> BRANCH -> FETCH
                         +-- HALT -> HALTED
```

Intermediate values are saved in the PC, instruction register, source operand registers, ALU register, and data register. The shared memory is addressed by PC for fetch and by the result bus for load/store operations.

While executing, `result` is high impedance. It is driven only in `HALTED`; reset clears the PC and FSM state but does not erase general registers or memory.

## Core CPU and Datapath Files

| File | Role |
|---|---|
| [`single_cycle_riscv.vhd`](single_cycle_riscv.vhd) | Top-level structural single-cycle CPU. |
| [`single_cycle_datapath.vhdl`](single_cycle_datapath.vhdl) | Single-cycle fetch, decode, execute, memory, and write-back datapath. |
| [`single_cycle_controller.vhdl`](single_cycle_controller.vhdl) | Decodes opcode/funct fields and creates the single-cycle control word. |
| [`multi_cycle_riscv.vhdl`](multi_cycle_riscv.vhdl) | Top-level structural multi-cycle CPU. |
| [`multi_cycle_datapath.vhdl`](multi_cycle_datapath.vhdl) | Multi-cycle datapath with address, instruction, operand, ALU, data, and result registers. |
| [`multi_cycle_controller.vhdl`](multi_cycle_controller.vhdl) | FSM that schedules fetch, decode, memory, execute, write-back, branch, halt, and reset behavior. |

## Reusable Components

| File | Role |
|---|---|
| [`alu.vhdl`](alu.vhdl) | 32-bit combinational ALU with AND, OR, XOR, ADD, and SUB operations plus a zero flag. |
| [`adder_32.vhdl`](adder_32.vhdl) | 32-bit unsigned wraparound adder used for PC+4 and branch addresses. |
| [`extend_unit.vhdl`](extend_unit.vhdl) | Reconstructs and sign-extends I, U, S, B, and J immediates. |
| [`register_file.vhdl`](register_file.vhdl) | 32-register file with two read ports and one clocked write port; `x0` is always zero. |
| [`register_32.vhdl`](register_32.vhdl) | Generic enabled 32-bit register for multi-cycle pipeline/intermediate values. |
| [`program_counter.vhdl`](program_counter.vhdl) | Always-updating 32-bit PC for the single-cycle datapath. |
| [`pc.vhdl`](pc.vhdl) | Enabled, asynchronously resettable 32-bit PC for the multi-cycle datapath. |
| [`mux_2to1.vhdl`](mux_2to1.vhdl) | Combinational 32-bit 2:1 data mux. |
| [`mux_3to1.vhdl`](mux_3to1.vhdl) | Combinational 32-bit 3:1 data mux. |
| [`tri_state_buffer.vhd`](tri_state_buffer.vhd) | Exposes or disconnects a 32-bit bus with `Z` and no internal storage. |

## Memory Modules

All memory blocks are 1 KiB, byte-addressed arrays. Addresses are interpreted with `address(9 DOWNTO 2)` as a word index; the low two address bits are not used. Words are stored little-endian.

| File | Role |
|---|---|
| [`instruction_memory.vhdl`](instruction_memory.vhdl) | Read-only 1-KiB Part 1 program memory for the single-cycle CPU. |
| [`data_memory.vhdl`](data_memory.vhdl) | Synchronous-write 1-KiB data RAM for the single-cycle CPU. |
| [`part2_memory.vhdl`](part2_memory.vhdl) | Combined instruction/data memory for multi-cycle Part 2; replaces `part3_memory.vhdl` when selected. |
| [`part3_memory.vhdl`](part3_memory.vhdl) | Configurable combined memory for multi-cycle Part 3. Its package controls `FIRST_VALUE`, `LAST_VALUE`, and `MASK_VALUE`. |

For separate single-cycle Part 1 operation, `instruction_memory.vhdl` is named `instr_mem` and `data_memory.vhdl` is named `data_mem`. For multi-cycle Parts 2 and 3, both program and data share an entity named `combined_mem`.

## Embedded Programs

### Single-Cycle Program

The Part 1 instruction memory:

1. Loads increment, limit, and target values from data memory.
2. Adds the increment to a counter.
3. Stores the counter.
4. Branches to reload and loop until the target is reached.
5. Loads and repeatedly self-loops on the result.

### Multi-Cycle Part 2

Part 2 initializes registers with `ADDI`, checks `ADD`, `SUB`, and `AND`, stores and reloads a word, tests taken and untaken branches, and executes the custom HALT instruction. It also contains branch-skipping/fallback stores that document control-flow behavior.

### Multi-Cycle Part 3

Part 3 computes:

```text
sum = sum of (i AND MASK_VALUE) for i = FIRST_VALUE ... LAST_VALUE
```

It stores the final sum at byte address 256 and `sum - (LAST_VALUE + 1)` at byte address 260. The input values are loaded from addresses 272, 276, and 280. The range and mask constants are exposed in [`part3_memory.vhdl`](part3_memory.vhdl), allowing the program to be parameterized by the test interval and masking value.

## Engineering Considerations

The implementation emphasizes architectural tradeoffs rather than only functional instruction execution:

- The single-cycle organization minimizes cycle count but duplicates or reserves hardware for every instruction path.
- The multi-cycle organization reduces hardware by sharing memory and ALU resources across fetch, decode, execute, memory, and write-back states.
- Intermediate register, PC, and FSM state distinguish architectural results from temporary datapath values.
- Register `x0` is protected against writes, preserving RISC-V-compatible zero-register behavior.
- Memory is word-oriented at the architecture level but implemented as byte-addressed storage.
- Reset behavior is explicitly separated from normal clocked updates.
