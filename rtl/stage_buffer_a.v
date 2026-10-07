`timescale 1ns / 1ps

module stage_buffer_a #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 11
)(
    input  wire                  clk,
    input  wire                  rst_n,

    // -------------------------------
    // Write port
    // -------------------------------
    input  wire                  write_enable,
    input  wire [ADDR_WIDTH-1:0]  write_addr,
    input  wire [DATA_WIDTH-1:0]  write_data,

    // -------------------------------
    // Read port A
    // -------------------------------
    input  wire                  read_a_enable,
    input  wire [ADDR_WIDTH-1:0]  read_a_addr,
    output reg  [DATA_WIDTH-1:0]  read_a_data,

    // -------------------------------
    // Read port B
    // -------------------------------
    input  wire                  read_b_enable,
    input  wire [ADDR_WIDTH-1:0]  read_b_addr,
    output reg  [DATA_WIDTH-1:0]  read_b_data
);

    (* ram_style = "block" *)
    reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

    integer i;

    always @(posedge clk) begin

        if (!rst_n) begin

            read_a_data <= {DATA_WIDTH{1'b0}};
            read_b_data <= {DATA_WIDTH{1'b0}};

        end
        else begin

            // ---------------------------
            // Write
            // ---------------------------
            if (write_enable) begin
                mem[write_addr] <= write_data;
            end

            // ---------------------------
            // Read port A
            // ---------------------------
            if (read_a_enable) begin
                read_a_data <= mem[read_a_addr];
            end

            // ---------------------------
            // Read port B
            // ---------------------------
            if (read_b_enable) begin
                read_b_data <= mem[read_b_addr];
            end

        end

    end

endmodule