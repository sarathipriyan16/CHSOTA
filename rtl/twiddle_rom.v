`timescale 1ns / 1ps

module twiddle_rom (
    input wire               clk,
    input wire               ifft_enable,
    input wire [9:0]         addr,

    output reg signed [15:0] twiddle_real,
    output reg signed [15:0] twiddle_imag
);

    /*
     * 2048-point FFT
     *
     * 1024 unique twiddle factors:
     *
     * k = 0 ... 1023
     *
     * FFT:
     *
     * W[k] = cos(theta) - j*sin(theta)
     *
     * theta = 2*pi*k/2048
     *
     * Q1.15 signed representation.
     */

    (* rom_style = "block" *)
    reg signed [15:0] twiddle_real_mem [0:1023];

    (* rom_style = "block" *)
    reg signed [15:0] twiddle_imag_mem [0:1023];


    /*
     * Load coefficient memories.
     */

    initial begin

        $readmemh(
            "twiddle_real_2048.mem",
            twiddle_real_mem
        );

        $readmemh(
            "twiddle_imag_2048.mem",
            twiddle_imag_mem
        );

    end


    /*
     * Synchronous ROM read.
     */

    always @(posedge clk) begin

        /*
         * Real component is identical for FFT and IFFT.
         */

        twiddle_real <= twiddle_real_mem[addr];


        /*
         * FFT:
         *
         *     imag = -sin(theta)
         *
         * IFFT:
         *
         *     imag = +sin(theta)
         *
         * Therefore IFFT uses the conjugate.
         */

        if (ifft_enable) begin

            /*
             * Special case:
             *
             * -32768 represents -1.0 in Q1.15.
             *
             * Its positive value +32768 cannot be represented
             * by signed 16-bit Q1.15.
             *
             * Saturate to +32767.
             */

            if (twiddle_imag_mem[addr] == -16'sd32768)

                twiddle_imag <= 16'sd32767;

            else

                twiddle_imag <= -twiddle_imag_mem[addr];

        end

        else begin

            twiddle_imag <= twiddle_imag_mem[addr];

        end

    end

endmodule