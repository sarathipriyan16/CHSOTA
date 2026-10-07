`timescale 1ns / 1ps

module chsota_tile_footprint #(

    parameter integer ADDR_WIDTH = 12,
    parameter integer TILE_SIZE  = 64

)(

    input wire [1:0] accelerator_id,

    output reg [ADDR_WIDTH-1:0] base_addr,

    output reg [ADDR_WIDTH-1:0] scrub_length,

    output reg [ADDR_WIDTH-1:0] tile_count,

    output reg [ADDR_WIDTH-1:0] word_count

);


    // =============================================================
    // SHARED BRAM TILE MAP
    //
    // 4096 words / 64 words per tile = 64 tiles
    //
    // Tile 0-3   : FIR
    // Tile 16     : MIMO
    // Tile 32-63  : FFT
    // =============================================================

    localparam integer FIR_BASE  = 0;
    localparam integer MIMO_BASE = 1024;
    localparam integer FFT_BASE  = 2048;


    always @(*) begin

        base_addr =
            {ADDR_WIDTH{1'b0}};

        scrub_length =
            {ADDR_WIDTH{1'b0}};

        tile_count =
            {ADDR_WIDTH{1'b0}};

        word_count =
            {ADDR_WIDTH{1'b0}};


        case (accelerator_id)

            // =====================================================
            // MIMO
            //
            // 4 output words
            // 1 complete 64-word tile is scrubbed.
            // =====================================================

            2'd0: begin

                base_addr =
                    MIMO_BASE;

                word_count =
                    12'd4;

                tile_count =
                    12'd1;

                scrub_length =
                    TILE_SIZE;

            end


            // =====================================================
            // FIR
            //
            // 256 active output/sample words
            //
            // 256 / 64 = 4 tiles
            // =====================================================

            2'd1: begin

                base_addr =
                    FIR_BASE;

                word_count =
                    12'd256;

                tile_count =
                    12'd4;

                scrub_length =
                    12'd256;

            end


            // =====================================================
            // FFT
            //
            // One 2048-point FFT frame
            //
            // 2048 / 64 = 32 tiles
            // =====================================================

            2'd2: begin

                base_addr =
                    FFT_BASE;

                word_count =
                    12'd2048;

                tile_count =
                    12'd32;

                scrub_length =
                    12'd2048;

            end


            default: begin

                base_addr =
                    {ADDR_WIDTH{1'b0}};

                scrub_length =
                    {ADDR_WIDTH{1'b0}};

                tile_count =
                    {ADDR_WIDTH{1'b0}};

                word_count =
                    {ADDR_WIDTH{1'b0}};

            end

        endcase

    end

endmodule