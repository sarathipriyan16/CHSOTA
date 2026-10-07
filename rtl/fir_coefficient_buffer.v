`timescale 1ns / 1ps

module fir_coefficient_buffer #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 10,
    parameter DEPTH      = 1024
)(
    input wire                          clk,
    input wire                          rst_n,

    input wire                          write_enable,
    input wire [ADDR_WIDTH-1:0]         write_address,
    input wire signed [DATA_WIDTH-1:0]  write_data,

    input wire                          read_enable,
    input wire [ADDR_WIDTH-1:0]         read_address,
    output reg signed [DATA_WIDTH-1:0]  read_data
);

    // =========================================================
    // BRAM
    // =========================================================

    (* ram_style = "block" *)
    reg signed [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // =========================================================
    // SYNCHRONOUS READ / WRITE
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n) begin
            read_data <= {DATA_WIDTH{1'b0}};
        end
        else begin

            if (write_enable) begin
                mem[write_address] <= write_data;
            end

            if (read_enable) begin
                read_data <= mem[read_address];
            end

        end

    end

endmodule