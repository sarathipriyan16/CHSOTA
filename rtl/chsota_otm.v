`timescale 1ns / 1ps

module chsota_otm #(
    parameter ADDR_WIDTH  = 12,
    parameter OWNER_WIDTH = 2
)(
    input wire clk,
    input wire reset,

    input wire transition_req,

    input wire [ADDR_WIDTH-1:0]
        request_addr,

    input wire [OWNER_WIDTH-1:0]
        requested_owner,

    input wire [OWNER_WIDTH-1:0]
        current_owner,

    input wire memory_available,

    output reg cthr_request,

    output reg [ADDR_WIDTH-1:0]
        cthr_addr,

    output reg [OWNER_WIDTH-1:0]
        cthr_current_owner,

    output reg [OWNER_WIDTH-1:0]
        cthr_requested_owner,

    output reg ownership_grant,

    output reg [OWNER_WIDTH-1:0]
        granted_owner,

    output reg transition_active,

    output reg transition_done,

    output reg metadata_update_valid,

    output reg [ADDR_WIDTH-1:0]
        metadata_update_addr,

    output reg [OWNER_WIDTH-1:0]
        metadata_update_owner
);

    always @(posedge clk) begin

        if (reset) begin

            cthr_request <= 1'b0;

            cthr_addr <=
                {ADDR_WIDTH{1'b0}};

            cthr_current_owner <=
                {OWNER_WIDTH{1'b0}};

            cthr_requested_owner <=
                {OWNER_WIDTH{1'b0}};

            ownership_grant <=
                1'b0;

            granted_owner <=
                {OWNER_WIDTH{1'b0}};

            transition_active <=
                1'b0;

            transition_done <=
                1'b0;

            metadata_update_valid <=
                1'b0;

            metadata_update_addr <=
                {ADDR_WIDTH{1'b0}};

            metadata_update_owner <=
                {OWNER_WIDTH{1'b0}};

        end

        else begin

            ownership_grant <= 1'b0;

            transition_done <= 1'b0;

            cthr_request <= 1'b0;

            metadata_update_valid <= 1'b0;


            // =================================================
            // NEW REQUEST
            // =================================================

            if (
                transition_req &&
                !transition_active
            ) begin

                cthr_addr <=
                    request_addr;

                cthr_current_owner <=
                    current_owner;

                cthr_requested_owner <=
                    requested_owner;


                if (memory_available) begin

                    ownership_grant <=
                        1'b1;

                    granted_owner <=
                        requested_owner;

                    transition_active <=
                        1'b0;

                    transition_done <=
                        1'b1;

                    metadata_update_valid <=
                        1'b1;

                    metadata_update_addr <=
                        request_addr;

                    metadata_update_owner <=
                        requested_owner;

                end

                else begin

                    transition_active <=
                        1'b1;

                    cthr_request <=
                        1'b1;

                end

            end


            // =================================================
            // ACTIVE TRANSITION
            // =================================================

            else if (
                transition_active
            ) begin

                cthr_request <=
                    1'b1;

                if (memory_available) begin

                    ownership_grant <=
                        1'b1;

                    granted_owner <=
                        cthr_requested_owner;

                    transition_active <=
                        1'b0;

                    transition_done <=
                        1'b1;

                    cthr_request <=
                        1'b0;

                    metadata_update_valid <=
                        1'b1;

                    metadata_update_addr <=
                        cthr_addr;

                    metadata_update_owner <=
                        cthr_requested_owner;

                end

            end

        end

    end

endmodule