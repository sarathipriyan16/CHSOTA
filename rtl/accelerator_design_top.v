`timescale 1ns / 1ps

module accelerator_design_top (

    input wire clk,
    input wire rst_n,

    // =========================================================
    // MIMO CONTROL
    // =========================================================

    input wire mimo_start,
    output wire mimo_busy,
    output wire mimo_done,

    // MIMO SAMPLE WRITE
    input wire mimo_sample_write_enable,
    input wire [1:0] mimo_sample_antenna,
    input wire [31:0] mimo_sample_data,

    // MIMO WEIGHT WRITE
    input wire mimo_weight_write_enable,
    input wire [1:0] mimo_weight_beam,
    input wire [1:0] mimo_weight_antenna,
    input wire [31:0] mimo_weight_data,

    // MIMO OUTPUT READ
    input wire mimo_output_read_enable,
    input wire [1:0] mimo_output_beam,
    output wire [31:0] mimo_output_data,


    // =========================================================
    // FIR CONTROL
    // =========================================================

    input wire fir_start,
    output wire fir_busy,
    output wire fir_done,

    // FIR SAMPLE WRITE
    input wire fir_sample_write_enable,
    input wire [11:0] fir_sample_write_address,
    input wire signed [31:0] fir_sample_write_data,

    // FIR COEFFICIENT WRITE
    input wire fir_coefficient_write_enable,
    input wire [9:0] fir_coefficient_write_address,
    input wire signed [31:0] fir_coefficient_write_data,

    // FIR OUTPUT READ
    input wire fir_output_read_enable,
    input wire [11:0] fir_output_read_address,
    output wire signed [63:0] fir_output_read_data,


    // =========================================================
    // FFT CONTROL
    // =========================================================

    input wire fft_start,
    output wire fft_busy,
    output wire fft_done,

    // FFT INPUT WRITE
    input wire [3:0] fft_input_symbol,
    input wire [10:0] fft_input_sample,
    input wire [31:0] fft_input_data,
    input wire fft_input_write_enable,

    // FFT OUTPUT READ
    input wire [3:0] fft_output_symbol,
    input wire [10:0] fft_output_sample,
    input wire fft_output_read_enable,
    output wire [31:0] fft_output_data,

    // FFT / IFFT
    input wire fft_ifft_enable

);


    // =========================================================
    // MIMO ACCELERATOR
    // =========================================================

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


    // =========================================================
    // FIR ACCELERATOR
    // =========================================================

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


    // =========================================================
    // FFT ACCELERATOR
    // =========================================================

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

endmodule