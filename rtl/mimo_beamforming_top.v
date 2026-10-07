`timescale 1ns / 1ps

module mimo_beamforming_top #(
    parameter NUM_ANTENNAS = 4,
    parameter NUM_BEAMS    = 4
)(
    input wire clk,
    input wire rst_n,

    // =========================================================
    // CONTROL
    // =========================================================

    input wire start,
    output wire busy,
    output wire done,

    // =========================================================
    // SAMPLE MEMORY WRITE
    // =========================================================

    input wire sample_write_enable,
    input wire [1:0] sample_antenna,
    input wire [31:0] sample_data,

    // =========================================================
    // WEIGHT MEMORY WRITE
    // =========================================================

    input wire weight_write_enable,
    input wire [1:0] weight_beam,
    input wire [1:0] weight_antenna,
    input wire [31:0] weight_data,

    // =========================================================
    // OUTPUT MEMORY READ
    // =========================================================

    input wire output_read_enable,
    input wire [1:0] output_beam,

    output wire [31:0] output_data
);

    // =========================================================
    // CONTROLLER → MEMORY ADDRESSES
    // =========================================================

    wire [1:0] beam_index;
    wire [1:0] antenna_index;

    // =========================================================
    // SAMPLE BRAM OUTPUT
    // =========================================================

    wire signed [15:0] sample_real;
    wire signed [15:0] sample_imag;

    // =========================================================
    // WEIGHT BRAM OUTPUT
    // =========================================================

    wire signed [15:0] weight_real;
    wire signed [15:0] weight_imag;

    // =========================================================
    // OUTPUT BRAM WRITE
    // =========================================================

    wire output_write_enable;
    wire [1:0] output_write_beam;

    wire signed [15:0] output_real;
    wire signed [15:0] output_imag;

    // =========================================================
    // SAMPLE BRAM
    // =========================================================

    mimo_sample_buffer #(
        .NUM_ANTENNAS (NUM_ANTENNAS),
        .DATA_WIDTH   (16)
    )
    u_sample_buffer (

        .clk            (clk),
        .rst_n          (rst_n),

        .write_enable   (sample_write_enable),
        .write_antenna  (sample_antenna),
        .write_data     (sample_data),

        .read_antenna   (antenna_index),

        .read_real      (sample_real),
        .read_imag      (sample_imag)
    );

    // =========================================================
    // WEIGHT BRAM
    // =========================================================

    mimo_weight_buffer #(
        .NUM_ANTENNAS (NUM_ANTENNAS),
        .NUM_BEAMS    (NUM_BEAMS),
        .DATA_WIDTH   (16)
    )
    u_weight_buffer (

        .clk            (clk),
        .rst_n          (rst_n),

        .write_enable   (weight_write_enable),
        .write_beam     (weight_beam),
        .write_antenna  (weight_antenna),
        .write_data     (weight_data),

        .read_beam      (beam_index),
        .read_antenna   (antenna_index),

        .read_real      (weight_real),
        .read_imag      (weight_imag)
    );

    // =========================================================
    // MIMO CONTROLLER
    //
    // The controller is the ONLY block that owns the
    // accumulation state.
    // =========================================================

    mimo_controller #(
        .NUM_ANTENNAS (NUM_ANTENNAS),
        .NUM_BEAMS    (NUM_BEAMS)
    )
    u_controller (

        .clk                  (clk),
        .rst_n                (rst_n),
        .start                (start),

        .busy                 (busy),
        .done                 (done),

        .beam_index           (beam_index),
        .antenna_index        (antenna_index),

        .sample_real          (sample_real),
        .sample_imag          (sample_imag),

        .weight_real          (weight_real),
        .weight_imag          (weight_imag),

        .output_write_enable  (output_write_enable),
        .output_write_beam    (output_write_beam),

        .output_real          (output_real),
        .output_imag          (output_imag)
    );

    // =========================================================
    // OUTPUT BRAM
    // =========================================================

    mimo_output_buffer #(
        .NUM_BEAMS  (NUM_BEAMS),
        .DATA_WIDTH (16)
    )
    u_output_buffer (

        .clk             (clk),
        .rst_n           (rst_n),

        .write_enable    (output_write_enable),
        .write_beam      (output_write_beam),

        .write_real      (output_real),
        .write_imag      (output_imag),

        .read_beam       (output_beam),
        .read_enable     (output_read_enable),

        .read_data       (output_data)
    );

endmodule