`timescale 1ns / 1ps

module chsota_sse #(
    parameter ADDR_WIDTH   = 12,
    parameter DATA_WIDTH   = 32,
    parameter LENGTH_WIDTH = ADDR_WIDTH + 1
)(
    input wire clk,
    input wire reset,

    input wire start,

    input wire [ADDR_WIDTH-1:0]
        start_addr,

    input wire [LENGTH_WIDTH-1:0]
        length,

    // Asserted when the shared BRAM write port is occupied
    // by an accelerator write.
    input wire scrub_hold,

    output reg scrub_write_enable,

    output reg [ADDR_WIDTH-1:0]
        scrub_addr,

    output reg [DATA_WIDTH-1:0]
        scrub_data,

    output reg busy,

    output reg done
);

    reg [LENGTH_WIDTH-1:0]
        remaining;


    always @(posedge clk) begin

        if (reset) begin

            scrub_write_enable <= 1'b0;

            scrub_addr <=
                {ADDR_WIDTH{1'b0}};

            scrub_data <=
                {DATA_WIDTH{1'b0}};

            busy <= 1'b0;

            done <= 1'b0;

            remaining <=
                {LENGTH_WIDTH{1'b0}};

        end

        else begin

            // -------------------------------------------------
            // Default: DONE is a one-cycle pulse.
            // -------------------------------------------------

            done <= 1'b0;


            // =================================================
            // START SELECTIVE SCRUB
            // =================================================

            if (start && !busy) begin

                if (
                    length ==
                    {LENGTH_WIDTH{1'b0}}
                ) begin

                    scrub_write_enable <= 1'b0;

                    scrub_addr <=
                        start_addr;

                    scrub_data <=
                        {DATA_WIDTH{1'b0}};

                    remaining <=
                        {LENGTH_WIDTH{1'b0}};

                    busy <= 1'b0;

                    done <= 1'b1;

                end

                else begin

                    scrub_write_enable <= 1'b1;

                    scrub_addr <=
                        start_addr;

                    scrub_data <=
                        {DATA_WIDTH{1'b0}};

                    remaining <=
                        length;

                    busy <= 1'b1;

                end

            end


            // =================================================
            // ACTIVE SELECTIVE SCRUB
            // =================================================

            else if (busy) begin

                scrub_data <=
                    {DATA_WIDTH{1'b0}};


                // -------------------------------------------------
                // CTHR HOLD
                //
                // An accelerator is using the BRAM write port.
                // Do not advance the scrub pointer or decrement
                // remaining. The same scrub word will be retried.
                // -------------------------------------------------

                if (scrub_hold) begin

                    scrub_write_enable <= 1'b0;

                    scrub_addr <=
                        scrub_addr;

                    remaining <=
                        remaining;

                    busy <= 1'b1;

                end


                // -------------------------------------------------
                // LAST SCRUB WORD
                // -------------------------------------------------

                else if (
                    remaining ==
                    {{(LENGTH_WIDTH-1){1'b0}}, 1'b1}
                ) begin

                    scrub_write_enable <= 1'b1;

                    scrub_addr <=
                        scrub_addr;

                    remaining <=
                        {LENGTH_WIDTH{1'b0}};

                    busy <= 1'b0;

                    done <= 1'b1;

                end


                // -------------------------------------------------
                // CONTINUE SCRUB
                // -------------------------------------------------

                else begin

                    scrub_write_enable <= 1'b1;

                    scrub_addr <=
                        scrub_addr + 1'b1;

                    remaining <=
                        remaining - 1'b1;

                    busy <= 1'b1;

                end

            end


            // =================================================
            // IDLE
            // =================================================

            else begin

                scrub_write_enable <= 1'b0;

                busy <= 1'b0;

            end

        end

    end

endmodule