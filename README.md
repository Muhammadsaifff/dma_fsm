# DMA FSM — Direct Memory Access Finite State Machine

A Verilog implementation of a **Direct Memory Access (DMA) Finite State Machine controller** for managing data transfers between memory-mapped peripherals and system memory without direct CPU intervention.

## Features

* 7-state DMA control FSM
* Automatic source and destination address increment
* Configurable transfer length
* Read/write bus handshaking
* Transfer completion detection
* Transfer-active status indication
* Transfer-done pulse
* Word-based address increment (`+4` bytes)
* Supports zero-length, single-word, normal, and large transfers

## FSM Architecture

The controller uses the following seven states:

```text
                  ┌─────────┐
                  │  IDLE   │
                  └────┬────┘
                       │ start_transfer
                       ▼
                  ┌─────────┐
                  │  READ   │
                  └────┬────┘
                       ▼
               ┌─────────────┐
               │ WAIT_READ   │
               └──────┬──────┘
                      │ bus_op_done
                      ▼
                  ┌─────────┐
                  │  WRITE  │
                  └────┬────┘
                       ▼
               ┌─────────────┐
               │ WAIT_WRITE  │
               └──────┬──────┘
                      │ bus_op_done
                      ▼
               ┌─────────────┐
               │  INC_ADDR   │
               └──────┬──────┘
                      │
             ┌────────┴────────┐
             │                 │
      count != 0          count == 0
             │                 │
             ▼                 ▼
          ┌──────┐          ┌──────┐
          │ READ │          │ DONE │
          └──────┘          └──┬───┘
                               │
                               ▼
                            ┌──────┐
                            │ IDLE │
                            └──────┘
```

## Module Interface

### Inputs

| Port               |   Width | Description                                       |
| ------------------ | ------: | ------------------------------------------------- |
| `clk`              |   1 bit | Clock signal                                      |
| `rst`              |   1 bit | Active-low reset                                  |
| `start_transfer`   |   1 bit | Starts a DMA transfer                             |
| `src_addr_init`    | 32 bits | Initial source address                            |
| `dst_addr_init`    | 32 bits | Initial destination address                       |
| `length_init`      | 32 bits | Number of words to transfer                       |
| `bus_op_done`      |   1 bit | Indicates completion of the current bus operation |
| `read_data_buffer` | 32 bits | Data read from the source                         |

### Outputs

| Port               |   Width | Description                                  |
| ------------------ | ------: | -------------------------------------------- |
| `current_src_addr` | 32 bits | Current source address                       |
| `current_dst_addr` | 32 bits | Current destination address                  |
| `bus_read_req`     |   1 bit | Read request to the bus                      |
| `bus_write_req`    |   1 bit | Write request to the bus                     |
| `transfer_done`    |   1 bit | Indicates that the transfer is complete      |
| `transfer_active`  |   1 bit | Indicates that a DMA transfer is in progress |

## State Transitions

| Current State | Condition                           | Next State   |
| ------------- | ----------------------------------- | ------------ |
| `IDLE`        | `start_transfer && length_init > 0` | `READ`       |
| `IDLE`        | Otherwise                           | `IDLE`       |
| `READ`        | Unconditional                       | `WAIT_READ`  |
| `WAIT_READ`   | `bus_op_done == 1`                  | `WRITE`      |
| `WAIT_READ`   | `bus_op_done == 0`                  | `WAIT_READ`  |
| `WRITE`       | Unconditional                       | `WAIT_WRITE` |
| `WAIT_WRITE`  | `bus_op_done == 1`                  | `INC_ADDR`   |
| `WAIT_WRITE`  | `bus_op_done == 0`                  | `WAIT_WRITE` |
| `INC_ADDR`    | `transfer_count == 0`               | `DONE`       |
| `INC_ADDR`    | `transfer_count != 0`               | `READ`       |
| `DONE`        | Unconditional                       | `IDLE`       |

## Control Signals

| State        | `bus_read_req` | `bus_write_req` | `transfer_active` |
| ------------ | -------------: | --------------: | ----------------: |
| `IDLE`       |              0 |               0 |                 0 |
| `READ`       |              1 |               0 |                 1 |
| `WAIT_READ`  |              0 |               0 |                 1 |
| `WRITE`      |              0 |               1 |                 1 |
| `WAIT_WRITE` |              0 |               0 |                 1 |
| `INC_ADDR`   |              0 |               0 |                 1 |
| `DONE`       |              0 |               0 |                 0 |

## Transfer Operation

For every word transfer, the controller performs the following sequence:

1. Assert `bus_read_req`.
2. Wait for `bus_op_done`.
3. Capture/use the returned read data.
4. Assert `bus_write_req`.
5. Wait for `bus_op_done`.
6. Increment source and destination addresses by 4 bytes.
7. Decrement the transfer count.
8. Start the next transfer or enter `DONE`.

Because the controller transfers 32-bit words, addresses are incremented as:

```text
source_address      = source_address + 4
destination_address = destination_address + 4
```

## Usage Example

```verilog
dma_fsm uut (
    .clk(clk),
    .rst(rst),
    .start_transfer(start_transfer),

    .src_addr_init(32'h00001000),
    .dst_addr_init(32'h00002000),
    .length_init(32'd100),

    .bus_op_done(bus_ack),
    .read_data_buffer(read_data),

    .current_src_addr(src_addr),
    .current_dst_addr(dst_addr),

    .bus_read_req(read_req),
    .bus_write_req(write_req),

    .transfer_done(done),
    .transfer_active(active)
);
```

## Example Transfer

For:

```text
Source Address      = 0x00001000
Destination Address = 0x00002000
Length              = 4 words
```

The address sequence will be:

| Transfer | Source       | Destination  |
| -------: | ------------ | ------------ |
|        1 | `0x00001000` | `0x00002000` |
|        2 | `0x00001004` | `0x00002004` |
|        3 | `0x00001008` | `0x00002008` |
|        4 | `0x0000100C` | `0x0000200C` |

After the final write completes, the FSM enters `DONE` and then returns to `IDLE`.

## Simulation

### Prerequisites

The design can be simulated using any standard Verilog simulator, including:

* ModelSim / QuestaSim
* Icarus Verilog
* Verilator
* Vivado Simulator

### Icarus Verilog

Compile the design and testbench:

```bash
iverilog -o dma_fsm_tb.vvp dma_fsm.v dma_fsm_tb.v
```

Run the simulation:

```bash
vvp dma_fsm_tb.vvp
```

### ModelSim / QuestaSim

```tcl
vlib work
vlog dma_fsm.v dma_fsm_tb.v
vsim work.dma_fsm_tb
run -all
```

## Test Cases

The testbench should verify the following scenarios:

### 1. Normal Transfer

Transfer multiple words, for example:

```text
length_init = 4
```

Verify that:

* Four read operations occur.
* Four write operations occur.
* Source address increments by 4.
* Destination address increments by 4.
* `transfer_done` is asserted after the final transfer.

### 2. Zero-Length Transfer

```text
length_init = 0
```

The FSM should remain in `IDLE` and should not start a transfer.

### 3. Single-Word Transfer

```text
length_init = 1
```

The controller should perform exactly one read/write operation and then complete the transfer.

### 4. Large Transfer

Test with a larger value such as:

```text
length_init = 10
```

Verify that all transfers complete correctly and the address/count management remains correct.

## Waveform Analysis

The following signals should be monitored during simulation:

| Signal             | Expected Behavior                          |
| ------------------ | ------------------------------------------ |
| `state`            | Follows the defined FSM sequence           |
| `bus_read_req`     | High only during `READ`                    |
| `bus_write_req`    | High only during `WRITE`                   |
| `current_src_addr` | Increments by 4 after each transfer        |
| `current_dst_addr` | Increments by 4 after each transfer        |
| `transfer_count`   | Decrements after each completed transfer   |
| `transfer_active`  | High while a transfer is in progress       |
| `transfer_done`    | Pulses when the transfer completes         |
| `bus_op_done`      | Completes the current read/write operation |

## Project Structure

```text
DMA-FSM/
├── dma_fsm.v
├── dma_fsm_tb.v
└── README.md
```

## Applications

A DMA controller of this type can be used as a basic building block for:

* Memory-to-memory transfers
* Peripheral-to-memory transfers
* Memory-to-peripheral transfers
* FPGA-based SoC systems
* Bus controller experiments
* Hardware design and verification labs

## License

This project is provided for **educational and learning purposes**.
