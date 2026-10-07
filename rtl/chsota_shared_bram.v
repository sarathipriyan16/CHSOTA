`timescale 1ns / 1ps

module chsota_shared_bram #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 12
)(
    input wire clk,
    input wire reset,

    input wire write_enable,

    input wire [ADDR_WIDTH-1:0]
        write_addr,

    input wire [DATA_WIDTH-1:0]
        write_data,

    input wire read_enable,

    input wire [ADDR_WIDTH-1:0]
        read_addr,

    output reg [DATA_WIDTH-1:0]
        read_data
);

    localparam integer DEPTH =
        (1 << ADDR_WIDTH);

    reg [DATA_WIDTH-1:0]
        memory [0:DEPTH-1];

    integer i;

    // ============================================================
    // INITIALIZE SHARED MEMORY
    // ============================================================

    initial begin

        for (
            i = 0;
            i < DEPTH;
            i = i + 1
        ) begin

            memory[i] =
                {DATA_WIDTH{1'b0}};

        end

    end


    // ============================================================
    // MEMORY WRITE
    // ============================================================

    always @(posedge clk) begin

        if (write_enable) begin

            memory[write_addr] <=
                write_data;

        end

    end


    // ============================================================
    // SHARED MEMORY READ
    //
    // read_data has ONLY ONE DRIVER:
    // this combinational block.
    //
    // During reset:
    //     read_data = 0
    //
    // When read_enable = 0:
    //     read_data = 0
    //
    // When read_enable = 1:
    //     read_data = selected memory word.
    // ============================================================

    always @(*) begin

        if (reset) begin

            read_data =
                {DATA_WIDTH{1'b0}};

        end

        else if (read_enable) begin

            read_data =
                memory[read_addr];

        end

        else begin

            read_data =
                {DATA_WIDTH{1'b0}};

        end

    end

endmodule