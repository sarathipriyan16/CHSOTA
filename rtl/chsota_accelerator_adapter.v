`timescale 1ns / 1ps

// ================================================================
// CHSOTA ACCELERATOR ADAPTER
//
// Accelerator mapping:
//
//   accelerator 0 -> MIMO
//   accelerator 1 -> FIR
//   accelerator 2 -> FFT
//
// IMPORTANT:
//   accelerator_write_enable is treated as a REQUEST to CHSOTA.
//   It must NOT depend on accelerator_grant.
//
//   Otherwise:
//
//       request -> grant -> request
//
//   creates a combinational dependency/deadlock.
//
// ================================================================

module chsota_accelerator_adapter #(

    parameter integer NUM_ACCELERATORS = 3,
    parameter integer ADDR_WIDTH       = 12,
    parameter integer DATA_WIDTH       = 32

)(

    input wire clk,
    input wire rst_n,

    // ============================================================
    // ACCELERATOR CONTROL
    // ============================================================

    input wire [2:0] accelerator_start,

    output wire [2:0] accelerator_busy,
    output wire [2:0] accelerator_done,

    // ============================================================
    // CHSOTA GRANT
    //
    // Grant is observed by the adapter but is NOT used to
    // generate the request signal.
    // ============================================================

    input wire [2:0] accelerator_grant,

    // ============================================================
    // CHSOTA REQUEST / WRITE INTERFACE
    // ============================================================

    output reg [2:0] accelerator_write_enable,

    output reg [(NUM_ACCELERATORS*ADDR_WIDTH)-1:0]
        accelerator_write_addr_bus,

    output reg [(NUM_ACCELERATORS*DATA_WIDTH)-1:0]
        accelerator_write_data_bus,

    // ============================================================
    // MIMO
    // ============================================================

    input wire mimo_sample_write_enable,
    input wire [1:0] mimo_sample_antenna,
    input wire [31:0] mimo_sample_data,

    input wire mimo_weight_write_enable,
    input wire [1:0] mimo_weight_beam,
    input wire [1:0] mimo_weight_antenna,
    input wire [31:0] mimo_weight_data,

    input wire mimo_output_read_enable,
    input wire [1:0] mimo_output_beam,

    output wire [31:0] mimo_output_data,

    // ============================================================
    // FIR
    // ============================================================

    input wire fir_sample_write_enable,
    input wire [11:0] fir_sample_write_address,
    input wire signed [31:0] fir_sample_write_data,

    input wire fir_coefficient_write_enable,
    input wire [9:0] fir_coefficient_write_address,
    input wire signed [31:0] fir_coefficient_write_data,

    input wire fir_output_read_enable,
    input wire [11:0] fir_output_read_address,

    output wire signed [63:0] fir_output_read_data,

    // ============================================================
    // FFT
    // ============================================================

    input wire [3:0] fft_input_symbol,
    input wire [10:0] fft_input_sample,
    input wire [31:0] fft_input_data,
    input wire fft_input_write_enable,

    input wire [3:0] fft_output_symbol,
    input wire [10:0] fft_output_sample,
    input wire fft_output_read_enable,

    output wire [31:0] fft_output_data,

    input wire fft_ifft_enable

);

    // ============================================================
    // INTERNAL ACCELERATOR STATUS
    // ============================================================

    wire mimo_busy;
    wire mimo_done;

    wire fir_busy;
    wire fir_done;

    wire fft_busy;
    wire fft_done;

    // ============================================================
    // START SIGNALS
    // ============================================================

    wire mimo_start;
    wire fir_start;
    wire fft_start;

    assign mimo_start = accelerator_start[0];
    assign fir_start  = accelerator_start[1];
    assign fft_start  = accelerator_start[2];

    // ============================================================
    // BUSY / DONE
    // ============================================================

    assign accelerator_busy[0] = mimo_busy;
    assign accelerator_busy[1] = fir_busy;
    assign accelerator_busy[2] = fft_busy;

    assign accelerator_done[0] = mimo_done;
    assign accelerator_done[1] = fir_done;
    assign accelerator_done[2] = fft_done;

    // ============================================================
    // MIMO ACCELERATOR
    // ============================================================

    mimo_beamforming_top #(
        .NUM_ANTENNAS(4),
        .NUM_BEAMS(4)
    )
    u_mimo_accelerator (

        .clk(clk),
        .rst_n(rst_n),

        .start(mimo_start),

        .busy(mimo_busy),
        .done(mimo_done),

        .sample_write_enable(
            mimo_sample_write_enable
        ),

        .sample_antenna(
            mimo_sample_antenna
        ),

        .sample_data(
            mimo_sample_data
        ),

        .weight_write_enable(
            mimo_weight_write_enable
        ),

        .weight_beam(
            mimo_weight_beam
        ),

        .weight_antenna(
            mimo_weight_antenna
        ),

        .weight_data(
            mimo_weight_data
        ),

        .output_read_enable(
            mimo_output_read_enable
        ),

        .output_beam(
            mimo_output_beam
        ),

        .output_data(
            mimo_output_data
        )

    );

    // ============================================================
    // FIR ACCELERATOR
    // ============================================================

    fir_accelerator_top #(
        .NUM_TAPS(32),
        .NUM_SAMPLES(256)
    )
    u_fir_accelerator (

        .clk(clk),
        .rst_n(rst_n),

        .start(fir_start),

        .busy(fir_busy),
        .done(fir_done),

        .sample_write_enable(
            fir_sample_write_enable
        ),

        .sample_write_address(
            fir_sample_write_address
        ),

        .sample_write_data(
            fir_sample_write_data
        ),

        .coefficient_write_enable(
            fir_coefficient_write_enable
        ),

        .coefficient_write_address(
            fir_coefficient_write_address
        ),

        .coefficient_write_data(
            fir_coefficient_write_data
        ),

        .output_read_enable(
            fir_output_read_enable
        ),

        .output_read_address(
            fir_output_read_address
        ),

        .output_read_data(
            fir_output_read_data
        )

    );

    // ============================================================
    // FFT ACCELERATOR
    // ============================================================

    fft_accelerator #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(11)
    )
    u_fft_accelerator (

        .clk(clk),
        .rst_n(rst_n),

        .start(fft_start),

        .busy(fft_busy),
        .done(fft_done),

        .input_symbol(
            fft_input_symbol
        ),

        .input_sample(
            fft_input_sample
        ),

        .input_data(
            fft_input_data
        ),

        .input_write_enable(
            fft_input_write_enable
        ),

        .output_symbol(
            fft_output_symbol
        ),

        .output_sample(
            fft_output_sample
        ),

        .output_read_enable(
            fft_output_read_enable
        ),

        .output_data(
            fft_output_data
        ),

        .ifft_enable(
            fft_ifft_enable
        )

    );

    // ============================================================
    // CHSOTA REQUEST BUS
    //
    // IMPORTANT:
    //
    // accelerator_write_enable is a REQUEST.
    //
    // It must NOT be gated by accelerator_grant.
    //
    // The CHSOTA arbiter receives the request and generates
    // accelerator_grant.
    //
    // ============================================================

    always @(*) begin

        accelerator_write_enable = 3'b000;

        accelerator_write_addr_bus = {
            (NUM_ACCELERATORS*ADDR_WIDTH){1'b0}
        };

        accelerator_write_data_bus = {
            (NUM_ACCELERATORS*DATA_WIDTH){1'b0}
        };

        // --------------------------------------------------------
        // MIMO REQUEST
        //
        // The output-read operation indicates that the MIMO
        // result is available for transfer to shared memory.
        // --------------------------------------------------------

        accelerator_write_enable[0] =
            mimo_output_read_enable;

        accelerator_write_addr_bus[5:0] =
            {
                4'b0000,
                mimo_output_beam
            };

        accelerator_write_data_bus[31:0] =
            mimo_output_data;

        // --------------------------------------------------------
        // FIR REQUEST
        // --------------------------------------------------------

        accelerator_write_enable[1] =
            fir_output_read_enable;

        accelerator_write_addr_bus[11:6] =
            fir_output_read_address[5:0];

        accelerator_write_data_bus[63:32] =
            fir_output_read_data[31:0];

        // --------------------------------------------------------
        // FFT REQUEST
        // --------------------------------------------------------

        accelerator_write_enable[2] =
            fft_output_read_enable;

        accelerator_write_addr_bus[17:12] =
            fft_output_sample[5:0];

        accelerator_write_data_bus[95:64] =
            fft_output_data;

    end

endmodule