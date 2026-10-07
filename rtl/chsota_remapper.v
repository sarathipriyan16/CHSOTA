`timescale 1ns / 1ps

module chsota_remapper #(
    parameter ADDR_WIDTH = 12
)(
    input wire [ADDR_WIDTH-1:0]
        input_addr,

    input wire [ADDR_WIDTH-1:0]
        base_addr,

    input wire enable,

    output wire [ADDR_WIDTH-1:0]
        remapped_addr
);

    wire [ADDR_WIDTH:0]
        address_sum;


    assign address_sum =
        {1'b0, base_addr} +
        {1'b0, input_addr};


    assign remapped_addr =
        enable ?
        address_sum[ADDR_WIDTH-1:0] :
        input_addr;

endmodule