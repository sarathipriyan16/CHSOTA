`timescale 1ns / 1ps

module chsota_cthr #(
    parameter ADDR_WIDTH = 12,
    parameter SAFE_GAP   = 4
)(
    input wire enable,

    input wire [ADDR_WIDTH-1:0]
        scrub_ptr,

    input wire [ADDR_WIDTH-1:0]
        write_ptr,

    output reg continue_mode,
    output reg merge_mode,
    output reg fence_mode
);

    reg [ADDR_WIDTH-1:0] address_gap;

    always @(*) begin

        continue_mode = 1'b0;
        merge_mode    = 1'b0;
        fence_mode    = 1'b0;

        address_gap = {ADDR_WIDTH{1'b0}};

        if (!enable) begin

            continue_mode = 1'b0;
            merge_mode    = 1'b0;
            fence_mode    = 1'b0;

        end

        // =====================================================
        // MERGE MODE
        //
        // Accelerator and scrubber refer to the same BRAM word.
        // The controller must serialize the conflicting write.
        // =====================================================

        else if (write_ptr == scrub_ptr) begin

            merge_mode = 1'b1;

        end

        // =====================================================
        // ACCELERATOR WRITE IS AHEAD OF SCRUB POINTER
        // =====================================================

        else if (write_ptr > scrub_ptr) begin

            address_gap =
                write_ptr - scrub_ptr;

            if (address_gap >= SAFE_GAP) begin

                continue_mode = 1'b1;

            end

            else begin

                fence_mode = 1'b1;

            end

        end

        // =====================================================
        // SCRUB POINTER IS AHEAD OF ACCELERATOR WRITE
        // =====================================================

        else begin

            address_gap =
                scrub_ptr - write_ptr;

            if (address_gap >= SAFE_GAP) begin

                continue_mode = 1'b1;

            end

            else begin

                fence_mode = 1'b1;

            end

        end

    end

endmodule