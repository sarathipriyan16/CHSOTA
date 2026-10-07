`timescale 1ns / 1ps

module input_buffer #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 11,
    parameter SYMBOL_WIDTH = 4
)(
    input  wire                     clk,
    input  wire                     rst_n,

    // =========================================================
    // WRITE INTERFACE
    // =========================================================

    input  wire                     write_enable,
    input  wire [SYMBOL_WIDTH-1:0]  write_symbol,
    input  wire [ADDR_WIDTH-1:0]    write_sample,
    input  wire [DATA_WIDTH-1:0]    write_data,

    // =========================================================
    // READ PORT A
    // =========================================================

    input  wire                     read_a_enable,
    input  wire [SYMBOL_WIDTH-1:0]  read_a_symbol,
    input  wire [ADDR_WIDTH-1:0]    read_a_sample,

    output reg [DATA_WIDTH-1:0]     read_a_data,

    // =========================================================
    // READ PORT B
    // =========================================================

    input  wire                     read_b_enable,
    input  wire [SYMBOL_WIDTH-1:0]  read_b_symbol,
    input  wire [ADDR_WIDTH-1:0]    read_b_sample,

    output reg [DATA_WIDTH-1:0]     read_b_data
);

    // =========================================================
    // MEMORY
    //
    // 16 symbols × 2048 samples
    // =========================================================

    (* ram_style = "block" *)
    reg [DATA_WIDTH-1:0]
        mem [0:(1 << (ADDR_WIDTH + SYMBOL_WIDTH))-1];

    // =========================================================
    // ADDRESS GENERATION
    //
    // Symbol occupies upper address bits.
    // Sample occupies lower address bits.
    // =========================================================

    wire [ADDR_WIDTH + SYMBOL_WIDTH - 1:0] write_addr;
    wire [ADDR_WIDTH + SYMBOL_WIDTH - 1:0] read_addr_a;
    wire [ADDR_WIDTH + SYMBOL_WIDTH - 1:0] read_addr_b;

    assign write_addr =
        {write_symbol, write_sample};

    assign read_addr_a =
        {read_a_symbol, read_a_sample};

    assign read_addr_b =
        {read_b_symbol, read_b_sample};

    // =========================================================
    // SYNCHRONOUS MEMORY
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            read_a_data <= {DATA_WIDTH{1'b0}};
            read_b_data <= {DATA_WIDTH{1'b0}};

        end
        else begin

            // -------------------------------------------------
            // WRITE
            // -------------------------------------------------

            if (write_enable) begin
                mem[write_addr] <= write_data;
            end

            // -------------------------------------------------
            // READ PORT A
            // -------------------------------------------------

            if (read_a_enable) begin
                read_a_data <= mem[read_addr_a];
            end

            // -------------------------------------------------
            // READ PORT B
            // -------------------------------------------------

            if (read_b_enable) begin
                read_b_data <= mem[read_addr_b];
            end

        end

    end

endmodule