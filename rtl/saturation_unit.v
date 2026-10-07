`timescale 1ns / 1ps

module saturation_unit (
    input wire signed [36:0] data_real,
    input wire signed [36:0] data_imag,

    output reg signed [35:0] saturated_real,
    output reg signed [35:0] saturated_imag
);

    /*
     * 36-bit signed range:
     *
     * Maximum =  2^35 - 1
     * Minimum = -2^35
     *
     * Because the input is 37 bits, the limits are represented
     * as 37-bit signed values.
     */

    localparam signed [36:0] MAX_VALUE = 37'sh07FFFFFFFF;

    localparam signed [36:0] MIN_VALUE = 37'sh1800000000;


    always @(*) begin

        /*
         * REAL
         */

        if (data_real > MAX_VALUE)
            saturated_real = 36'sh7FFFFFFFF;

        else if (data_real < MIN_VALUE)
            saturated_real = 36'sh800000000;

        else
            saturated_real = data_real[35:0];


        /*
         * IMAGINARY
         */

        if (data_imag > MAX_VALUE)
            saturated_imag = 36'sh7FFFFFFFF;

        else if (data_imag < MIN_VALUE)
            saturated_imag = 36'sh800000000;

        else
            saturated_imag = data_imag[35:0];

    end

endmodule