`timescale 1ns / 1ps

module chsota_multi_accel_arbiter #(
    parameter NUM_ACCELERATORS = 3,
    parameter ADDR_WIDTH       = 12,
    parameter DATA_WIDTH       = 32,
    parameter ID_WIDTH         = (NUM_ACCELERATORS <= 1) ? 1 :
                                 $clog2(NUM_ACCELERATORS)
)(
    input wire clk,
    input wire reset,

    input wire [NUM_ACCELERATORS-1:0]
        accelerator_write_enable,

    input wire [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        accelerator_write_addr_bus,

    input wire [NUM_ACCELERATORS*DATA_WIDTH-1:0]
        accelerator_write_data_bus,

    output reg [NUM_ACCELERATORS-1:0]
        accelerator_grant,

    output reg write_valid,

    output reg [ID_WIDTH-1:0]
        selected_accelerator,

    output reg [ADDR_WIDTH-1:0]
        selected_write_addr,

    output reg [DATA_WIDTH-1:0]
        selected_write_data
);

    integer i;

    reg grant_found;


    always @(*) begin

        accelerator_grant =
            {NUM_ACCELERATORS{1'b0}};

        write_valid = 1'b0;

        selected_accelerator =
            {ID_WIDTH{1'b0}};

        selected_write_addr =
            {ADDR_WIDTH{1'b0}};

        selected_write_data =
            {DATA_WIDTH{1'b0}};

        grant_found = 1'b0;


        for (
            i = 0;
            i < NUM_ACCELERATORS;
            i = i + 1
        ) begin

            if (
                accelerator_write_enable[i] &&
                !grant_found
            ) begin

                grant_found = 1'b1;

                accelerator_grant[i] =
                    1'b1;

                write_valid =
                    1'b1;

                selected_accelerator =
                    i;

                selected_write_addr =
                    accelerator_write_addr_bus[
                        i*ADDR_WIDTH +: ADDR_WIDTH
                    ];

                selected_write_data =
                    accelerator_write_data_bus[
                        i*DATA_WIDTH +: DATA_WIDTH
                    ];

            end

        end

    end

endmodule