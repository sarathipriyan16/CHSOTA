`timescale 1ns / 1ps

module butterfly_unit (
    input  wire signed [35:0] x_real,
    input  wire signed [35:0] x_imag,

    input  wire signed [35:0] y_real,
    input  wire signed [35:0] y_imag,

    input  wire signed [15:0] twiddle_real,
    input  wire signed [15:0] twiddle_imag,

    input  wire                scale_enable,

    output wire signed [35:0] out0_real,
    output wire signed [35:0] out0_imag,

    output wire signed [35:0] out1_real,
    output wire signed [35:0] out1_imag
);

    /*
     * ------------------------------------------------------------
     * Twiddle multiplication
     * ------------------------------------------------------------
     *
     * YW = Y * W
     *
     * complex_multiplier accepts:
     *
     *     36-bit complex data
     *     16-bit Q1.15 twiddle
     *
     * and returns 36-bit complex data.
     */

    wire signed [35:0] mult_real;
    wire signed [35:0] mult_imag;

    complex_multiplier u_complex_multiplier (
        .a_real      (y_real),
        .a_imag      (y_imag),

        .b_real      (twiddle_real),
        .b_imag      (twiddle_imag),

        .result_real (mult_real),
        .result_imag (mult_imag)
    );


    /*
     * ------------------------------------------------------------
     * 37-bit butterfly arithmetic
     * ------------------------------------------------------------
     *
     * A 36-bit + 36-bit operation can require 37 bits.
     *
     * Therefore the addition/subtraction is explicitly
     * extended to 37 bits before saturation.
     */

    wire signed [36:0] add_real;
    wire signed [36:0] add_imag;

    wire signed [36:0] sub_real;
    wire signed [36:0] sub_imag;

    assign add_real =
            {x_real[35], x_real} +
            {mult_real[35], mult_real};

    assign add_imag =
            {x_imag[35], x_imag} +
            {mult_imag[35], mult_imag};

    assign sub_real =
            {x_real[35], x_real} -
            {mult_real[35], mult_real};

    assign sub_imag =
            {x_imag[35], x_imag} -
            {mult_imag[35], mult_imag};


    /*
     * ------------------------------------------------------------
     * Scaling
     * ------------------------------------------------------------
     *
     * scale_enable = 1:
     *
     *     result = result / 2
     *
     * scale_enable = 0:
     *
     *     result remains unscaled.
     *
     * Arithmetic right shift preserves the sign.
     */

    wire signed [36:0] scaled_add_real;
    wire signed [36:0] scaled_add_imag;

    wire signed [36:0] scaled_sub_real;
    wire signed [36:0] scaled_sub_imag;

    assign scaled_add_real =
            scale_enable ?
            ($signed(add_real) >>> 1) :
            add_real;

    assign scaled_add_imag =
            scale_enable ?
            ($signed(add_imag) >>> 1) :
            add_imag;

    assign scaled_sub_real =
            scale_enable ?
            ($signed(sub_real) >>> 1) :
            sub_real;

    assign scaled_sub_imag =
            scale_enable ?
            ($signed(sub_imag) >>> 1) :
            sub_imag;


    /*
     * ------------------------------------------------------------
     * Saturation
     * ------------------------------------------------------------
     *
     * Convert the 37-bit arithmetic result back to the
     * 36-bit internal FFT datapath.
     */

    saturation_unit u_saturation_out0 (
        .data_real     (scaled_add_real),
        .data_imag     (scaled_add_imag),

        .saturated_real(out0_real),
        .saturated_imag(out0_imag)
    );


    saturation_unit u_saturation_out1 (
        .data_real     (scaled_sub_real),
        .data_imag     (scaled_sub_imag),

        .saturated_real(out1_real),
        .saturated_imag(out1_imag)
    );

endmodule