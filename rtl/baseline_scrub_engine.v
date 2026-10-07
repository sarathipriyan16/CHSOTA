`timescale 1ns / 1ps

module baseline_scrub_engine #(
    parameter integer ADDR_WIDTH   = 12,
    parameter integer DATA_WIDTH   = 32,
    parameter integer LENGTH_WIDTH = ADDR_WIDTH + 1
)(
    input  wire clk,
    input  wire rst_n,

    input  wire start,
    input  wire [ADDR_WIDTH-1:0] start_addr,
    input  wire [LENGTH_WIDTH-1:0] length,

    output reg write_enable,
    output reg [ADDR_WIDTH-1:0] write_addr,
    output reg [DATA_WIDTH-1:0] write_data,

    output reg busy,
    output reg done,
    output reg [LENGTH_WIDTH-1:0] words_scrubbed
);

    reg [LENGTH_WIDTH-1:0] remaining;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            write_enable <= 1'b0;
            write_addr <= {ADDR_WIDTH{1'b0}};
            write_data <= {DATA_WIDTH{1'b0}};

            busy <= 1'b0;
            done <= 1'b0;

            remaining <= {LENGTH_WIDTH{1'b0}};
            words_scrubbed <= {LENGTH_WIDTH{1'b0}};

        end

        else begin

            done <= 1'b0;
            write_enable <= 1'b0;

            // =====================================================
            // START
            // =====================================================

            if (start && !busy) begin

                write_addr <= start_addr;
                write_data <= {DATA_WIDTH{1'b0}};
                words_scrubbed <= {LENGTH_WIDTH{1'b0}};

                if (length == {LENGTH_WIDTH{1'b0}}) begin

                    busy <= 1'b0;
                    remaining <= {LENGTH_WIDTH{1'b0}};
                    done <= 1'b1;

                end

                else begin

                    busy <= 1'b1;
                    remaining <= length;

                end

            end

            // =====================================================
            // ACTIVE SCRUB
            // =====================================================

            else if (busy) begin

                write_enable <= 1'b1;

                write_data <=
                    {DATA_WIDTH{1'b0}};

                words_scrubbed <=
                    words_scrubbed + 1'b1;

                if (
                    remaining ==
                    {{(LENGTH_WIDTH-1){1'b0}},1'b1}
                ) begin

                    busy <= 1'b0;

                    remaining <=
                        {LENGTH_WIDTH{1'b0}};

                    done <= 1'b1;

                end

                else begin

                    remaining <=
                        remaining - 1'b1;

                    write_addr <=
                        write_addr + 1'b1;

                end

            end

        end

    end

endmodule