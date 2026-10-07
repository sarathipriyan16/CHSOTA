`timescale 1ns / 1ps

module chsota_omt #(
    parameter ADDR_WIDTH  = 12,
    parameter OWNER_WIDTH = 2,
    parameter DEPTH       = (1 << ADDR_WIDTH)
)(
    input wire clk,
    input wire reset,

    input wire write_enable,

    input wire [ADDR_WIDTH-1:0]
        write_addr,

    input wire [OWNER_WIDTH-1:0]
        write_owner,

    input wire read_enable,

    input wire [ADDR_WIDTH-1:0]
        read_addr,

    output reg [OWNER_WIDTH-1:0]
        read_owner
);

    (* ram_style = "block" *)
    reg [OWNER_WIDTH-1:0]
        owner_table [0:DEPTH-1];

    integer i;


    always @(posedge clk) begin

        if (reset) begin

            read_owner <=
                {OWNER_WIDTH{1'b0}};

            for (
                i = 0;
                i < DEPTH;
                i = i + 1
            ) begin

                owner_table[i] <=
                    {OWNER_WIDTH{1'b0}};

            end

        end

        else begin

            if (write_enable) begin

                owner_table[write_addr] <=
                    write_owner;

            end


            if (read_enable) begin

                if (
                    write_enable &&
                    (write_addr == read_addr)
                ) begin

                    read_owner <=
                        write_owner;

                end

                else begin

                    read_owner <=
                        owner_table[read_addr];

                end

            end

        end

    end

endmodule