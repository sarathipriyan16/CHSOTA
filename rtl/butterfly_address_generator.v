`timescale 1ns / 1ps

module butterfly_address_generator (
    input  wire [3:0]  stage,
    input  wire [10:0] butterfly_index,

    output reg  [10:0] address_a,
    output reg  [10:0] address_b,
    output reg  [9:0]  twiddle_address
);

    reg [10:0] half_distance;
    reg [10:0] group_number;
    reg [10:0] position;
    reg [10:0] group_start;

    always @(*) begin

        /*
         * Default values
         */
        half_distance  = 11'd1;
        group_number   = 11'd0;
        position       = 11'd0;
        group_start    = 11'd0;

        address_a      = 11'd0;
        address_b      = 11'd0;
        twiddle_address = 10'd0;

        /*
         * 2048-point radix-2 DIT FFT
         *
         * 11 stages:
         * stage 0 -> distance 1
         * stage 1 -> distance 2
         * ...
         * stage 10 -> distance 1024
         */

        case (stage)

            /* =====================================================
             * STAGE 0
             * distance = 1
             * pairs: 0/1, 2/3, 4/5, ...
             * twiddle = 0
             * ===================================================== */
            4'd0: begin

                half_distance = 11'd1;

                group_number = butterfly_index;

                position = 11'd0;

                group_start = butterfly_index << 1;

                address_a = group_start;

                address_b = group_start + 11'd1;

                twiddle_address = 10'd0;

            end


            /* =====================================================
             * STAGE 1
             * distance = 2
             *
             * pairs:
             * 0/2, 1/3,
             * 4/6, 5/7, ...
             *
             * twiddle step = 512
             * ===================================================== */
            4'd1: begin

                half_distance = 11'd2;

                group_number = butterfly_index >> 1;

                position = butterfly_index & 11'd1;

                group_start = group_number << 2;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 9;

            end


            /* =====================================================
             * STAGE 2
             * distance = 4
             * twiddle step = 256
             * ===================================================== */
            4'd2: begin

                half_distance = 11'd4;

                group_number = butterfly_index >> 2;

                position = butterfly_index & 11'd3;

                group_start = group_number << 3;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 8;

            end


            /* =====================================================
             * STAGE 3
             * distance = 8
             * twiddle step = 128
             * ===================================================== */
            4'd3: begin

                half_distance = 11'd8;

                group_number = butterfly_index >> 3;

                position = butterfly_index & 11'd7;

                group_start = group_number << 4;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 7;

            end


            /* =====================================================
             * STAGE 4
             * distance = 16
             * twiddle step = 64
             * ===================================================== */
            4'd4: begin

                half_distance = 11'd16;

                group_number = butterfly_index >> 4;

                position = butterfly_index & 11'd15;

                group_start = group_number << 5;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 6;

            end


            /* =====================================================
             * STAGE 5
             * distance = 32
             * twiddle step = 32
             * ===================================================== */
            4'd5: begin

                half_distance = 11'd32;

                group_number = butterfly_index >> 5;

                position = butterfly_index & 11'd31;

                group_start = group_number << 6;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 5;

            end


            /* =====================================================
             * STAGE 6
             * distance = 64
             * twiddle step = 16
             * ===================================================== */
            4'd6: begin

                half_distance = 11'd64;

                group_number = butterfly_index >> 6;

                position = butterfly_index & 11'd63;

                group_start = group_number << 7;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 4;

            end


            /* =====================================================
             * STAGE 7
             * distance = 128
             * twiddle step = 8
             * ===================================================== */
            4'd7: begin

                half_distance = 11'd128;

                group_number = butterfly_index >> 7;

                position = butterfly_index & 11'd127;

                group_start = group_number << 8;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 3;

            end


            /* =====================================================
             * STAGE 8
             * distance = 256
             * twiddle step = 4
             * ===================================================== */
            4'd8: begin

                half_distance = 11'd256;

                group_number = butterfly_index >> 8;

                position = butterfly_index & 11'd255;

                group_start = group_number << 9;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 2;

            end


            /* =====================================================
             * STAGE 9
             * distance = 512
             * twiddle step = 2
             * ===================================================== */
            4'd9: begin

                half_distance = 11'd512;

                group_number = butterfly_index >> 9;

                position = butterfly_index & 11'd511;

                group_start = group_number << 10;

                address_a = group_start + position;

                address_b = address_a + half_distance;

                twiddle_address = position << 1;

            end


            /* =====================================================
             * STAGE 10
             * distance = 1024
             * twiddle step = 1
             *
             * pairs:
             * 0/1024
             * 1/1025
             * ...
             * 1023/2047
             * ===================================================== */
            4'd10: begin

                half_distance = 11'd1024;

                group_number = 11'd0;

                position = butterfly_index;

                group_start = 11'd0;

                address_a = position;

                address_b = position + half_distance;

                twiddle_address = position[9:0];

            end


            /*
             * Invalid stage
             */
            default: begin

                half_distance   = 11'd1;
                group_number    = 11'd0;
                position        = 11'd0;
                group_start     = 11'd0;

                address_a       = 11'd0;
                address_b       = 11'd0;
                twiddle_address = 10'd0;

            end

        endcase

    end

endmodule