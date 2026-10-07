`timescale 1ns / 1ps

module bit_reverse_generator (
    input  wire [10:0] address_in,
    output wire [10:0] address_out
);

    /*
     * =========================================================
     * 2048-POINT FFT BIT REVERSAL
     * =========================================================
     *
     * 2048 = 2^11
     *
     * Therefore the address contains 11 bits.
     *
     * Input:
     *
     *     address_in[10:0]
     *
     * Output:
     *
     *     address_out[10:0]
     *
     * Output is the bit-reversed version of the input.
     * =========================================================
     */

    assign address_out[10] = address_in[0];
    assign address_out[9]  = address_in[1];
    assign address_out[8]  = address_in[2];
    assign address_out[7]  = address_in[3];
    assign address_out[6]  = address_in[4];
    assign address_out[5]  = address_in[5];
    assign address_out[4]  = address_in[6];
    assign address_out[3]  = address_in[7];
    assign address_out[2]  = address_in[8];
    assign address_out[1]  = address_in[9];
    assign address_out[0]  = address_in[10];

endmodule