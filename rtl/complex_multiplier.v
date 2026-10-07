`timescale 1ns / 1ps

module complex_multiplier (
    input wire signed [35:0] a_real,
    input wire signed [35:0] a_imag,

    input wire signed [15:0] b_real,
    input wire signed [15:0] b_imag,

    output wire signed [35:0] result_real,
    output wire signed [35:0] result_imag
);

    wire signed [51:0] mult_rr;
    wire signed [51:0] mult_ii;
    wire signed [51:0] mult_ri;
    wire signed [51:0] mult_ir;

    wire signed [52:0] real_product;
    wire signed [52:0] imag_product;

    wire signed [52:0] real_scaled;
    wire signed [52:0] imag_scaled;


    /*
     * Complex multiplication
     *
     * Real:
     * a_real*b_real - a_imag*b_imag
     *
     * Imaginary:
     * a_real*b_imag + a_imag*b_real
     */

    assign mult_rr = a_real * b_real;
    assign mult_ii = a_imag * b_imag;

    assign mult_ri = a_real * b_imag;
    assign mult_ir = a_imag * b_real;


    assign real_product =
            $signed(mult_rr) - $signed(mult_ii);

    assign imag_product =
            $signed(mult_ri) + $signed(mult_ir);


    /*
     * Q1.15 scaling
     */

    assign real_scaled =
            $signed(real_product) >>> 15;

    assign imag_scaled =
            $signed(imag_product) >>> 15;


    /*
     * 36-bit internal FFT datapath
     */

    assign result_real = real_scaled[35:0];
    assign result_imag = imag_scaled[35:0];

endmodule