`timescale 1ns / 1ps

module address_generator (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [3:0]  stage,
    input  wire [10:0] butterfly_index,

    input  wire        enable,

    output wire [10:0] input_address,

    output wire [10:0] address_a,
    output wire [10:0] address_b,

    output wire [9:0]  twiddle_address
);

    /*
     * Bit-reversed address
     */

    wire [10:0] bit_reverse_address;


    /*
     * Butterfly addresses
     */

    wire [10:0] butterfly_address_a;
    wire [10:0] butterfly_address_b;

    wire [9:0] butterfly_twiddle_address;


    /*
     * ------------------------------------------------------------
     * Bit-reversal generator
     * ------------------------------------------------------------
     *
     * Used when loading the first FFT stage.
     *
     * 2048-point FFT:
     * 11-bit address
     */

    bit_reverse_generator u_bit_reverse_generator (

        .address_in  (butterfly_index),

        .address_out (bit_reverse_address)

    );


    /*
     * ------------------------------------------------------------
     * Butterfly address generator
     * ------------------------------------------------------------
     */

    butterfly_address_generator u_butterfly_address_generator (

        .stage            (stage),

        .butterfly_index  (butterfly_index),

        .address_a        (butterfly_address_a),

        .address_b        (butterfly_address_b),

        .twiddle_address  (butterfly_twiddle_address)

    );


    /*
     * ------------------------------------------------------------
     * Outputs
     * ------------------------------------------------------------
     */

    assign input_address  = bit_reverse_address;

    assign address_a      = butterfly_address_a;

    assign address_b      = butterfly_address_b;

    assign twiddle_address = butterfly_twiddle_address;


endmodule