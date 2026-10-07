`timescale 1ns / 1ps

module fir_mac_engine #(
    parameter SAMPLE_WIDTH = 32,
    parameter COEFF_WIDTH  = 32,
    parameter ACC_WIDTH    = 64
)(
    input  wire signed [SAMPLE_WIDTH-1:0] sample_data,
    input  wire signed [COEFF_WIDTH-1:0] coefficient_data,

    input  wire signed [ACC_WIDTH-1:0] accumulator_in,

    output wire signed [ACC_WIDTH-1:0] product,
    output wire signed [ACC_WIDTH-1:0] scaled_product,
    output wire signed [ACC_WIDTH-1:0] accumulator_out
);

    // =========================================================
    // RAW MULTIPLICATION
    //
    // Q16 × Q16 = Q32
    // =========================================================

    wire signed [63:0] raw_product;

    assign raw_product =
        $signed(sample_data) *
        $signed(coefficient_data);

    assign product = raw_product;

    // =========================================================
    // Q32 -> Q16
    //
    // Arithmetic shift right by 16.
    // =========================================================

    assign scaled_product =
        raw_product >>> 16;

    // =========================================================
    // ACCUMULATION
    // =========================================================

    assign accumulator_out =
        accumulator_in + scaled_product;

endmodule