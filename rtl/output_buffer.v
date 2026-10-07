`timescale 1ns / 1ps

module output_buffer (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        write_enable,
    input  wire [3:0]  write_symbol,
    input  wire [10:0] write_sample,
    input  wire [31:0] write_data,

    input  wire        read_enable,
    input  wire [3:0]  read_symbol,
    input  wire [10:0] read_sample,
    output reg  [31:0] read_data
);

    /*
     * =========================================================
     * FFT/IFFT OUTPUT FRAME BUFFER
     * =========================================================
     *
     * Number of symbols       = 14
     * Samples per symbol      = 2048
     * Bits per complex sample = 32
     *
     * Total locations:
     *
     *     14 x 2048 = 28672
     *
     * Total logical storage:
     *
     *     28672 x 32 bits
     *     = 917504 bits
     *     = 112 KiB
     *
     * Data format:
     *
     *     [31:16] = Real / I
     *     [15:0]  = Imag / Q
     *
     * Address format:
     *
     *     [14:11] = Symbol index
     *     [10:0]  = Sample index
     *
     * Since:
     *
     *     2048 = 2^11
     *
     * the complete address is simply:
     *
     *     {symbol_index, sample_index}
     * =========================================================
     */

    /*
     * Tell Vivado to prefer Block RAM implementation.
     */
    (* ram_style = "block" *)
    reg [31:0] memory [0:28671];

    /*
     * Internal physical/logical addresses.
     */
    wire [14:0] write_address;
    wire [14:0] read_address;

    /*
     * Address generation.
     */
    assign write_address = {write_symbol, write_sample};
    assign read_address  = {read_symbol, read_sample};

    /*
     * =========================================================
     * SYNCHRONOUS BRAM OPERATION
     * =========================================================
     *
     * Write occurs on the rising edge.
     *
     * Read is synchronous:
     * the requested data appears in read_data after
     * the rising clock edge.
     * =========================================================
     */

    always @(posedge clk) begin

        if (write_enable) begin
            memory[write_address] <= write_data;
        end

        if (read_enable) begin
            read_data <= memory[read_address];
        end

    end

endmodule