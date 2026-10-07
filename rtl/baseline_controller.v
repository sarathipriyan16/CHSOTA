`timescale 1ns / 1ps

module baseline_controller (

    input wire clk,
    input wire rst_n,

    input wire start,

    output reg fir_start,
    input wire fir_done,

    output reg mimo_start,
    input wire mimo_done,

    output reg fft_start,
    input wire fft_done,

    output reg scrub_start,
    input wire scrub_done,

    output reg busy,
    output reg done,

    output reg [31:0] total_cycles,
    output reg [31:0] fir_cycles,
    output reg [31:0] mimo_cycles,
    output reg [31:0] fft_cycles,

    output reg [31:0] fir_to_mimo_latency,
    output reg [31:0] mimo_to_fft_latency,

    output reg [31:0] full_scrub_1_cycles,
    output reg [31:0] full_scrub_2_cycles
);

    localparam ST_IDLE       = 4'd0;
    localparam ST_FIR_START  = 4'd1;
    localparam ST_FIR_WAIT   = 4'd2;
    localparam ST_SCRUB1     = 4'd3;
    localparam ST_MIMO_START = 4'd4;
    localparam ST_MIMO_WAIT  = 4'd5;
    localparam ST_SCRUB2     = 4'd6;
    localparam ST_FFT_START  = 4'd7;
    localparam ST_FFT_WAIT   = 4'd8;
    localparam ST_DONE       = 4'd9;

    reg [3:0] state;

    reg [31:0] cycle_counter;
    reg [31:0] accel_counter;
    reg [31:0] transition_counter;
    reg [31:0] scrub_counter;


    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state <= ST_IDLE;

            cycle_counter <= 32'd0;
            accel_counter <= 32'd0;
            transition_counter <= 32'd0;
            scrub_counter <= 32'd0;

            fir_start <= 1'b0;
            mimo_start <= 1'b0;
            fft_start <= 1'b0;
            scrub_start <= 1'b0;

            busy <= 1'b0;
            done <= 1'b0;

            total_cycles <= 32'd0;

            fir_cycles <= 32'd0;
            mimo_cycles <= 32'd0;
            fft_cycles <= 32'd0;

            fir_to_mimo_latency <= 32'd0;
            mimo_to_fft_latency <= 32'd0;

            full_scrub_1_cycles <= 32'd0;
            full_scrub_2_cycles <= 32'd0;

        end

        else begin

            fir_start <= 1'b0;
            mimo_start <= 1'b0;
            fft_start <= 1'b0;
            scrub_start <= 1'b0;

            done <= 1'b0;


            if (busy)
                cycle_counter <=
                    cycle_counter + 1'b1;


            case (state)

                // =====================================================
                // IDLE
                // =====================================================

                ST_IDLE: begin

                    busy <= 1'b0;

                    if (start) begin

                        busy <= 1'b1;

                        cycle_counter <= 32'd0;

                        accel_counter <= 32'd0;

                        transition_counter <= 32'd0;

                        scrub_counter <= 32'd0;

                        total_cycles <= 32'd0;

                        fir_cycles <= 32'd0;
                        mimo_cycles <= 32'd0;
                        fft_cycles <= 32'd0;

                        fir_to_mimo_latency <= 32'd0;
                        mimo_to_fft_latency <= 32'd0;

                        full_scrub_1_cycles <= 32'd0;
                        full_scrub_2_cycles <= 32'd0;

                        state <= ST_FIR_START;

                    end

                end


                // =====================================================
                // FIR START
                // =====================================================

                ST_FIR_START: begin

                    fir_start <= 1'b1;

                    accel_counter <= 32'd0;

                    state <= ST_FIR_WAIT;

                end


                // =====================================================
                // FIR WAIT
                // =====================================================

                ST_FIR_WAIT: begin

                    accel_counter <=
                        accel_counter + 1'b1;

                    if (fir_done) begin

                        fir_cycles <=
                            accel_counter + 1'b1;

                        transition_counter <=
                            32'd0;

                        scrub_counter <=
                            32'd0;

                        state <= ST_SCRUB1;

                    end

                end


                // =====================================================
                // FULL SCRUB #1
                // =====================================================

                ST_SCRUB1: begin

                    transition_counter <=
                        transition_counter + 1'b1;


                    if (scrub_counter == 32'd0) begin

                        scrub_start <= 1'b1;

                        scrub_counter <=
                            32'd1;

                    end

                    else if (scrub_done) begin

                        full_scrub_1_cycles <=
                            scrub_counter;

                        fir_to_mimo_latency <=
                            transition_counter + 1'b1;

                        accel_counter <=
                            32'd0;

                        state <= ST_MIMO_START;

                    end

                    else begin

                        scrub_counter <=
                            scrub_counter + 1'b1;

                    end

                end


                // =====================================================
                // MIMO START
                // =====================================================

                ST_MIMO_START: begin

                    mimo_start <= 1'b1;

                    accel_counter <= 32'd0;

                    state <= ST_MIMO_WAIT;

                end


                // =====================================================
                // MIMO WAIT
                // =====================================================

                ST_MIMO_WAIT: begin

                    accel_counter <=
                        accel_counter + 1'b1;

                    if (mimo_done) begin

                        mimo_cycles <=
                            accel_counter + 1'b1;

                        transition_counter <=
                            32'd0;

                        scrub_counter <=
                            32'd0;

                        state <= ST_SCRUB2;

                    end

                end


                // =====================================================
                // FULL SCRUB #2
                // =====================================================

                ST_SCRUB2: begin

                    transition_counter <=
                        transition_counter + 1'b1;


                    if (scrub_counter == 32'd0) begin

                        scrub_start <= 1'b1;

                        scrub_counter <=
                            32'd1;

                    end

                    else if (scrub_done) begin

                        full_scrub_2_cycles <=
                            scrub_counter;

                        mimo_to_fft_latency <=
                            transition_counter + 1'b1;

                        accel_counter <=
                            32'd0;

                        state <= ST_FFT_START;

                    end

                    else begin

                        scrub_counter <=
                            scrub_counter + 1'b1;

                    end

                end


                // =====================================================
                // FFT START
                // =====================================================

                ST_FFT_START: begin

                    fft_start <= 1'b1;

                    accel_counter <=
                        32'd0;

                    state <= ST_FFT_WAIT;

                end


                // =====================================================
                // FFT WAIT
                // =====================================================

                ST_FFT_WAIT: begin

                    accel_counter <=
                        accel_counter + 1'b1;

                    if (fft_done) begin

                        fft_cycles <=
                            accel_counter + 1'b1;

                        total_cycles <=
                            cycle_counter + 1'b1;

                        state <= ST_DONE;

                    end

                end


                // =====================================================
                // DONE
                // =====================================================

                ST_DONE: begin

                    busy <= 1'b0;

                    done <= 1'b1;

                    state <= ST_IDLE;

                end


                default: begin

                    state <= ST_IDLE;

                    busy <= 1'b0;

                    done <= 1'b0;

                end

            endcase

        end

    end

endmodule