`timescale 1ns / 1ps

module baseline_chsota_comparison_top #(
    parameter NUM_TAPS          = 32,
    parameter NUM_SAMPLES       = 256,
    parameter NUM_ANTENNAS      = 4,
    parameter NUM_BEAMS         = 4,
    parameter SHARED_DATA_WIDTH = 32,
    parameter SHARED_ADDR_WIDTH = 12,
    parameter OWNER_WIDTH       = 2,
    parameter TILE_SIZE         = 64
)(
    input  wire clk,
    input  wire rst_n,
    input  wire start,

    output reg comparison_busy,
    output reg comparison_done,
    output reg [1:0] active_system,

    output wire [31:0] baseline_total_cycles,
    output wire [31:0] baseline_fir_cycles,
    output wire [31:0] baseline_mimo_cycles,
    output wire [31:0] baseline_fft_cycles,
    output wire [31:0] baseline_arbitration_count,
    output wire [31:0] baseline_contention_count,

    output reg [31:0] chsota_total_cycles,
    output reg [31:0] chsota_fir_cycles,
    output reg [31:0] chsota_mimo_cycles,
    output reg [31:0] chsota_fft_cycles,

    output reg [31:0] chsota_scrub_busy_cycles,
    output reg [31:0] chsota_ownership_grant_count,

    output reg [31:0] chsota_continue_cycles,
    output reg [31:0] chsota_merge_cycles,
    output reg [31:0] chsota_fence_cycles,
    output reg [31:0] chsota_scrub_hold_cycles,

    output reg signed [32:0] cycle_difference,

    output wire [31:0] baseline_fir_to_mimo_latency,
    output wire [31:0] baseline_mimo_to_fft_latency,
    output wire [31:0] baseline_full_scrub_1_cycles,
    output wire [31:0] baseline_full_scrub_2_cycles,

    output wire [31:0] chsota_fir_scrub_cycles,
    output wire [31:0] chsota_mimo_scrub_cycles,
    output wire [31:0] chsota_fir_scrub_words,
    output wire [31:0] chsota_mimo_scrub_words,
    output wire [31:0] chsota_fir_tiles,
    output wire [31:0] chsota_mimo_tiles,
    output wire [31:0] chsota_fft_tiles,
    output wire [31:0] chsota_fir_ownership_latency,
    output wire [31:0] chsota_mimo_ownership_latency,
    output reg  [1:0]  chsota_last_granted_owner,

    output wire [2:0] chsota_accelerator_busy,
    output wire [2:0] chsota_accelerator_done,

    output wire chsota_scrub_busy,
    output wire chsota_scrub_done,

    output wire chsota_ownership_grant,
    output wire [OWNER_WIDTH-1:0] chsota_granted_owner,

    output wire chsota_continue_mode,
    output wire chsota_merge_mode,
    output wire chsota_fence_mode,
    output wire chsota_scrub_hold
);

    localparam SYS_IDLE     = 2'b00;
    localparam SYS_BASELINE = 2'b01;
    localparam SYS_CHSOTA   = 2'b10;
    localparam SYS_COMPLETE = 2'b11;

    localparam OWNER_MIMO = 2'd0;
    localparam OWNER_FIR  = 2'd1;
    localparam OWNER_FFT  = 2'd2;

    localparam ST_IDLE       = 5'd0;
    localparam ST_BASE_WAIT  = 5'd1;
    localparam ST_FIR_START  = 5'd2;
    localparam ST_FIR_WAIT   = 5'd3;
    localparam ST_MIMO_START = 5'd4;
    localparam ST_MIMO_WAIT  = 5'd5;
    localparam ST_FFT_START  = 5'd6;
    localparam ST_FFT_WAIT   = 5'd7;
    localparam ST_COMPLETE   = 5'd8;

    reg [4:0] state;

    /* ============================================================
       BASELINE
       ============================================================ */

    reg baseline_start;

    wire baseline_busy;
    wire baseline_done;


    baseline_top #(
        .NUM_TAPS(NUM_TAPS),
        .NUM_SAMPLES(NUM_SAMPLES),
        .NUM_ANTENNAS(NUM_ANTENNAS),
        .NUM_BEAMS(NUM_BEAMS),
        .SHARED_DATA_WIDTH(SHARED_DATA_WIDTH),
        .SHARED_ADDR_WIDTH(SHARED_ADDR_WIDTH)
    )
    u_baseline (
        .clk(clk),
        .rst_n(rst_n),
        .start(baseline_start),
        .busy(baseline_busy),
        .done(baseline_done),

        .total_cycles(baseline_total_cycles),
        .fir_cycles(baseline_fir_cycles),
        .mimo_cycles(baseline_mimo_cycles),
        .fft_cycles(baseline_fft_cycles),

        .arbitration_count(baseline_arbitration_count),
        .contention_count(baseline_contention_count),

        .fir_to_mimo_latency(baseline_fir_to_mimo_latency),
        .mimo_to_fft_latency(baseline_mimo_to_fft_latency),

        .full_scrub_1_cycles(baseline_full_scrub_1_cycles),
        .full_scrub_2_cycles(baseline_full_scrub_2_cycles)
    );

    /* ============================================================
       CHSOTA CONTROL
       ============================================================ */

    reg [2:0] chsota_start;

    wire [2:0] chsota_busy_int;
    wire [2:0] chsota_done_int;

    assign chsota_accelerator_busy = chsota_busy_int;
    assign chsota_accelerator_done = chsota_done_int;

    /* ============================================================
       SCRUB CONTROL
       ============================================================ */

    reg chsota_scrub_start;

    reg [SHARED_ADDR_WIDTH-1:0] chsota_scrub_start_addr;
    reg [SHARED_ADDR_WIDTH-1:0] chsota_scrub_length;

    /* ============================================================
       OWNERSHIP CONTROL
       ============================================================ */

    reg chsota_ownership_request;

    reg [SHARED_ADDR_WIDTH-1:0] chsota_ownership_request_addr;

    reg [OWNER_WIDTH-1:0] chsota_current_owner;
    reg [OWNER_WIDTH-1:0] chsota_requested_owner;

    /* ============================================================
       UNUSED DATA OUTPUTS
       ============================================================ */

    wire [31:0] mimo_output_data_unused;
    wire signed [63:0] fir_output_data_unused;
    wire [31:0] fft_output_data_unused;

    wire [SHARED_DATA_WIDTH-1:0] memory_read_data_unused;
    wire [OWNER_WIDTH-1:0] metadata_owner_unused;

    /* ============================================================
       CHSOTA SYSTEM
       ============================================================ */

    chsota_final_system #(
        .NUM_ACCELERATORS(3),
        .ADDR_WIDTH(SHARED_ADDR_WIDTH),
        .DATA_WIDTH(SHARED_DATA_WIDTH),
        .OWNER_WIDTH(OWNER_WIDTH)
    )
    u_chsota (
        .clk(clk),
        .rst_n(rst_n),

        .accelerator_start(chsota_start),
        .accelerator_busy(chsota_busy_int),
        .accelerator_done(chsota_done_int),

        .scrub_start(chsota_scrub_start),
        .scrub_start_addr(chsota_scrub_start_addr),
        .scrub_length(chsota_scrub_length),

        .scrub_busy(chsota_scrub_busy),
        .scrub_done(chsota_scrub_done),

        .ownership_request(chsota_ownership_request),
        .ownership_request_addr(chsota_ownership_request_addr),
        .current_owner(chsota_current_owner),
        .requested_owner(chsota_requested_owner),

        .memory_available(1'b1),

        .ownership_grant(chsota_ownership_grant),
        .granted_owner(chsota_granted_owner),

        .continue_mode(chsota_continue_mode),
        .merge_mode(chsota_merge_mode),
        .fence_mode(chsota_fence_mode),
        .scrub_hold(chsota_scrub_hold),

        .mimo_sample_write_enable(1'b0),
        .mimo_sample_antenna(2'd0),
        .mimo_sample_data(32'd0),

        .mimo_weight_write_enable(1'b0),
        .mimo_weight_beam(2'd0),
        .mimo_weight_antenna(2'd0),
        .mimo_weight_data(32'd0),

        .mimo_output_read_enable(1'b0),
        .mimo_output_beam(2'd0),
        .mimo_output_data(mimo_output_data_unused),

        .fir_sample_write_enable(1'b0),
        .fir_sample_write_address(12'd0),
        .fir_sample_write_data(32'd0),

        .fir_coefficient_write_enable(1'b0),
        .fir_coefficient_write_address(10'd0),
        .fir_coefficient_write_data(32'd0),

        .fir_output_read_enable(1'b0),
        .fir_output_read_address(12'd0),
        .fir_output_read_data(fir_output_data_unused),

        .fft_input_symbol(4'd0),
        .fft_input_sample(11'd0),
        .fft_input_data(32'd0),
        .fft_input_write_enable(1'b0),

        .fft_output_symbol(4'd0),
        .fft_output_sample(11'd0),
        .fft_output_read_enable(1'b0),
        .fft_output_data(fft_output_data_unused),

        .fft_ifft_enable(1'b0),

        .memory_read_enable(1'b0),
        .memory_read_addr({SHARED_ADDR_WIDTH{1'b0}}),
        .memory_read_data(memory_read_data_unused),

        .metadata_read_enable(1'b0),
        .metadata_read_addr({SHARED_ADDR_WIDTH{1'b0}}),
        .metadata_read_owner(metadata_owner_unused)
    );

    /* ============================================================
       TILE FOOTPRINT
       ============================================================ */

    reg [1:0] footprint_id;

    wire [SHARED_ADDR_WIDTH-1:0] footprint_base_addr;
    wire [SHARED_ADDR_WIDTH-1:0] footprint_scrub_length;
    wire [SHARED_ADDR_WIDTH-1:0] footprint_tile_count;
    wire [SHARED_ADDR_WIDTH-1:0] footprint_word_count;

    chsota_tile_footprint #(
        .ADDR_WIDTH(SHARED_ADDR_WIDTH),
        .TILE_SIZE(TILE_SIZE)
    )
    u_footprint (
        .accelerator_id(footprint_id),
        .base_addr(footprint_base_addr),
        .scrub_length(footprint_scrub_length),
        .tile_count(footprint_tile_count),
        .word_count(footprint_word_count)
    );

    /* ============================================================
       MEASUREMENT REGISTERS
       ============================================================ */

    reg [31:0] cycle_counter;
    reg [31:0] accel_counter;

    reg [31:0] fir_scrub_counter;
    reg [31:0] mimo_scrub_counter;

    reg [31:0] fir_transition_counter;
    reg [31:0] mimo_transition_counter;

    reg [31:0] fir_ownership_counter;
    reg [31:0] mimo_ownership_counter;

    reg fir_scrub_started;
    reg mimo_scrub_started;

    reg fir_ownership_started;
    reg mimo_ownership_started;

    reg [31:0] chsota_fir_scrub_cycles_int;
    reg [31:0] chsota_mimo_scrub_cycles_int;

    reg [31:0] chsota_fir_scrub_words_int;
    reg [31:0] chsota_mimo_scrub_words_int;

    reg [31:0] chsota_fir_tiles_int;
    reg [31:0] chsota_mimo_tiles_int;
    reg [31:0] chsota_fft_tiles_int;

    reg [31:0] chsota_fir_ownership_latency_int;
    reg [31:0] chsota_mimo_ownership_latency_int;

    reg [31:0] chsota_fir_to_mimo_latency;
    reg [31:0] chsota_mimo_to_fft_latency;

    reg fir_finished;
    reg mimo_finished;

    assign chsota_fir_scrub_cycles = chsota_fir_scrub_cycles_int;
    assign chsota_mimo_scrub_cycles = chsota_mimo_scrub_cycles_int;
    assign chsota_fir_scrub_words = chsota_fir_scrub_words_int;
    assign chsota_mimo_scrub_words = chsota_mimo_scrub_words_int;
    assign chsota_fir_tiles = chsota_fir_tiles_int;
    assign chsota_mimo_tiles = chsota_mimo_tiles_int;
    assign chsota_fft_tiles = chsota_fft_tiles_int;
    assign chsota_fir_ownership_latency = chsota_fir_ownership_latency_int;
    assign chsota_mimo_ownership_latency = chsota_mimo_ownership_latency_int;

    /* ============================================================
       MAIN FSM
       ============================================================ */

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            state <= ST_IDLE;

            baseline_start <= 1'b0;
            chsota_start <= 3'b000;

            chsota_scrub_start <= 1'b0;
            chsota_scrub_start_addr <= {SHARED_ADDR_WIDTH{1'b0}};
            chsota_scrub_length <= {SHARED_ADDR_WIDTH{1'b0}};

            chsota_ownership_request <= 1'b0;
            chsota_ownership_request_addr <= {SHARED_ADDR_WIDTH{1'b0}};

            chsota_current_owner <= OWNER_FIR;
            chsota_requested_owner <= OWNER_MIMO;

            footprint_id <= 2'd0;

            comparison_busy <= 1'b0;
            comparison_done <= 1'b0;
            active_system <= SYS_IDLE;

            cycle_counter <= 32'd0;
            accel_counter <= 32'd0;

            fir_scrub_counter <= 32'd0;
            mimo_scrub_counter <= 32'd0;

            fir_transition_counter <= 32'd0;
            mimo_transition_counter <= 32'd0;

            fir_ownership_counter <= 32'd0;
            mimo_ownership_counter <= 32'd0;

            fir_scrub_started <= 1'b0;
            mimo_scrub_started <= 1'b0;

            fir_ownership_started <= 1'b0;
            mimo_ownership_started <= 1'b0;

            fir_finished <= 1'b0;
            mimo_finished <= 1'b0;

            chsota_total_cycles <= 32'd0;

            chsota_fir_cycles <= 32'd0;
            chsota_mimo_cycles <= 32'd0;
            chsota_fft_cycles <= 32'd0;

            chsota_scrub_busy_cycles <= 32'd0;
            chsota_ownership_grant_count <= 32'd0;

            chsota_continue_cycles <= 32'd0;
            chsota_merge_cycles <= 32'd0;
            chsota_fence_cycles <= 32'd0;
            chsota_scrub_hold_cycles <= 32'd0;

            cycle_difference <= 33'sd0;
            chsota_last_granted_owner <= OWNER_FIR;

            chsota_fir_scrub_cycles_int <= 32'd0;
            chsota_mimo_scrub_cycles_int <= 32'd0;

            chsota_fir_scrub_words_int <= 32'd0;
            chsota_mimo_scrub_words_int <= 32'd0;

            chsota_fir_tiles_int <= 32'd0;
            chsota_mimo_tiles_int <= 32'd0;
            chsota_fft_tiles_int <= 32'd0;

            chsota_fir_ownership_latency_int <= 32'd0;
            chsota_mimo_ownership_latency_int <= 32'd0;

            chsota_fir_to_mimo_latency <= 32'd0;
            chsota_mimo_to_fft_latency <= 32'd0;

        end
        else begin

            baseline_start <= 1'b0;
            chsota_start <= 3'b000;
            chsota_scrub_start <= 1'b0;
            chsota_ownership_request <= 1'b0;
           

            if (comparison_busy)
                cycle_counter <= cycle_counter + 1'b1;

            if (comparison_busy && chsota_scrub_busy)
                chsota_scrub_busy_cycles <=
                    chsota_scrub_busy_cycles + 1'b1;

            if (comparison_busy && chsota_ownership_grant)
                chsota_ownership_grant_count <=
                    chsota_ownership_grant_count + 1'b1;

            if (comparison_busy && chsota_continue_mode)
                chsota_continue_cycles <=
                    chsota_continue_cycles + 1'b1;

            if (comparison_busy && chsota_merge_mode)
                chsota_merge_cycles <=
                    chsota_merge_cycles + 1'b1;

            if (comparison_busy && chsota_fence_mode)
                chsota_fence_cycles <=
                    chsota_fence_cycles + 1'b1;

            if (comparison_busy && chsota_scrub_hold)
                chsota_scrub_hold_cycles <=
                    chsota_scrub_hold_cycles + 1'b1;

            /*
             * FIX:
             * Transition counters now measure only the active
             * ownership transition.
             */

            if (comparison_busy && fir_ownership_started)
                fir_transition_counter <=
                    fir_transition_counter + 1'b1;

            if (comparison_busy && mimo_ownership_started)
                mimo_transition_counter <=
                    mimo_transition_counter + 1'b1;

            case (state)

                /* =================================================
                   IDLE
                   ================================================= */

                ST_IDLE: begin

                    comparison_busy <= 1'b0;
                    active_system <= SYS_IDLE;

                    if (start) begin
                        comparison_done <= 1'b0;
                        comparison_busy <= 1'b1;
                        active_system <= SYS_BASELINE;

                        baseline_start <= 1'b1;

                        cycle_counter <= 32'd0;

                        state <= ST_BASE_WAIT;

                    end
                end


                /* =================================================
                   WAIT FOR BASELINE
                   ================================================= */

                ST_BASE_WAIT: begin

                    comparison_busy <= 1'b1;
                    active_system <= SYS_BASELINE;

                    if (baseline_done) begin

                        cycle_counter <= 32'd0;
                        accel_counter <= 32'd0;

                        fir_scrub_counter <= 32'd0;
                        mimo_scrub_counter <= 32'd0;

                        fir_transition_counter <= 32'd0;
                        mimo_transition_counter <= 32'd0;

                        fir_ownership_counter <= 32'd0;
                        mimo_ownership_counter <= 32'd0;

                        fir_scrub_started <= 1'b0;
                        mimo_scrub_started <= 1'b0;

                        fir_ownership_started <= 1'b0;
                        mimo_ownership_started <= 1'b0;

                        fir_finished <= 1'b0;
                        mimo_finished <= 1'b0;

                        chsota_total_cycles <= 32'd0;

                        chsota_fir_cycles <= 32'd0;
                        chsota_mimo_cycles <= 32'd0;
                        chsota_fft_cycles <= 32'd0;

                        chsota_scrub_busy_cycles <= 32'd0;
                        chsota_ownership_grant_count <= 32'd0;

                        chsota_continue_cycles <= 32'd0;
                        chsota_merge_cycles <= 32'd0;
                        chsota_fence_cycles <= 32'd0;
                        chsota_scrub_hold_cycles <= 32'd0;

                        cycle_difference <= 33'sd0;

                        chsota_fir_scrub_cycles_int <= 32'd0;
                        chsota_mimo_scrub_cycles_int <= 32'd0;

                        chsota_fir_scrub_words_int <= 32'd0;
                        chsota_mimo_scrub_words_int <= 32'd0;

                        chsota_fir_tiles_int <= 32'd0;
                        chsota_mimo_tiles_int <= 32'd0;
                        chsota_fft_tiles_int <= 32'd0;

                        chsota_fir_ownership_latency_int <= 32'd0;
                        chsota_mimo_ownership_latency_int <= 32'd0;

                        chsota_fir_to_mimo_latency <= 32'd0;
                        chsota_mimo_to_fft_latency <= 32'd0;

                        footprint_id <= 2'd1;

                        active_system <= SYS_CHSOTA;

                        state <= ST_FIR_START;
                    end
                end


                /* =================================================
                   FIR START
                   ================================================= */

                ST_FIR_START: begin

                    comparison_busy <= 1'b1;
                    active_system <= SYS_CHSOTA;

                    chsota_start <= 3'b010;

                    accel_counter <= 32'd0;

                    fir_finished <= 1'b0;

                    state <= ST_FIR_WAIT;

                end


                /* =================================================
                   FIR WAIT
                   ================================================= */

                ST_FIR_WAIT: begin

                    comparison_busy <= 1'b1;
                    active_system <= SYS_CHSOTA;

                    accel_counter <= accel_counter + 1'b1;

                    if (chsota_done_int[1] && !fir_finished) begin

                        fir_finished <= 1'b1;

                        chsota_fir_cycles <=
                            accel_counter + 1'b1;

                        /*
                         * FIR selective scrub.
                         *
                         * Footprint module supplies the actual
                         * footprint instead of hard-coding it.
                         */

                        footprint_id <= 2'd1;

                        chsota_fir_scrub_words_int <=
                            footprint_word_count;

                        chsota_fir_tiles_int <=
                            footprint_tile_count;

                        chsota_scrub_start_addr <=
                            footprint_base_addr;

                        chsota_scrub_length <=
                            footprint_scrub_length;

                        chsota_scrub_start <= 1'b1;

                        fir_scrub_started <= 1'b1;
                        fir_scrub_counter <= 32'd0;

                        /*
                         * FIR -> MIMO ownership transition.
                         *
                         * FIX:
                         * Reset transition counter exactly when
                         * the request is issued.
                         */

                        chsota_ownership_request_addr <=
                            footprint_base_addr;

                        chsota_current_owner <=
                            OWNER_FIR;

                        chsota_requested_owner <=
                            OWNER_MIMO;

                        chsota_ownership_request <= 1'b1;

                        fir_ownership_started <= 1'b1;

                        fir_ownership_counter <= 32'd0;

                        fir_transition_counter <= 32'd0;

                        /*
                         * MIMO starts immediately.
                         */

                        chsota_start <= 3'b001;

                        accel_counter <= 32'd0;

                        state <= ST_MIMO_WAIT;

                    end

                end


                /* =================================================
                   MIMO WAIT
                   ================================================= */

                ST_MIMO_WAIT: begin

                    comparison_busy <= 1'b1;
                    active_system <= SYS_CHSOTA;

                    accel_counter <= accel_counter + 1'b1;

                    /*
                     * FIR scrub measurement.
                     */

                    if (fir_scrub_started) begin

                        if (chsota_scrub_busy)
                            fir_scrub_counter <=
                                fir_scrub_counter + 1'b1;

                        if (chsota_scrub_done) begin

                            chsota_fir_scrub_cycles_int <=
                                fir_scrub_counter + 1'b1;

                            fir_scrub_started <= 1'b0;

                        end
                    end

                    /*
                     * FIR -> MIMO ownership measurement.
                     */

                    if (fir_ownership_started) begin

                        fir_ownership_counter <=
                            fir_ownership_counter + 1'b1;

                        if (chsota_ownership_grant) begin
                            chsota_last_granted_owner <= chsota_granted_owner;

                            chsota_fir_ownership_latency_int <=
                                fir_ownership_counter + 1'b1;

                            chsota_fir_to_mimo_latency <=
                                fir_transition_counter + 1'b1;

                            fir_ownership_started <= 1'b0;

                        end
                    end

                    /*
                     * MIMO completion.
                     */

                    if (chsota_done_int[0] && !mimo_finished) begin

                        mimo_finished <= 1'b1;

                        chsota_mimo_cycles <=
                            accel_counter + 1'b1;

                        /*
                         * MIMO selective scrub.
                         */

                        footprint_id <= 2'd0;

                        chsota_mimo_scrub_words_int <=
                            footprint_word_count;

                        chsota_mimo_tiles_int <=
                            footprint_tile_count;

                        chsota_scrub_start_addr <=
                            footprint_base_addr;

                        chsota_scrub_length <=
                            footprint_scrub_length;

                        chsota_scrub_start <= 1'b1;

                        mimo_scrub_started <= 1'b1;
                        mimo_scrub_counter <= 32'd0;

                        /*
                         * MIMO -> FFT ownership transition.
                         *
                         * FIX:
                         * Reset transition counter exactly when
                         * the request is issued.
                         */

                        chsota_ownership_request_addr <=
                            footprint_base_addr;

                        chsota_current_owner <=
                            OWNER_MIMO;

                        chsota_requested_owner <=
                            OWNER_FFT;

                        chsota_ownership_request <= 1'b1;

                        mimo_ownership_started <= 1'b1;

                        mimo_ownership_counter <= 32'd0;

                        mimo_transition_counter <= 32'd0;

                        /*
                         * FFT starts immediately.
                         */

                        chsota_start <= 3'b100;

                        accel_counter <= 32'd0;

                        state <= ST_FFT_WAIT;

                    end

                end


                /* =================================================
                   FFT WAIT
                   ================================================= */

                ST_FFT_WAIT: begin

                    comparison_busy <= 1'b1;
                    active_system <= SYS_CHSOTA;

                    accel_counter <= accel_counter + 1'b1;

                    /*
                     * MIMO scrub measurement.
                     */

                    if (mimo_scrub_started) begin

                        if (chsota_scrub_busy)
                            mimo_scrub_counter <=
                                mimo_scrub_counter + 1'b1;

                        if (chsota_scrub_done) begin

                            chsota_mimo_scrub_cycles_int <=
                                mimo_scrub_counter + 1'b1;

                            mimo_scrub_started <= 1'b0;

                        end
                    end

                    /*
                     * MIMO -> FFT ownership measurement.
                     */

                    if (mimo_ownership_started) begin

                        mimo_ownership_counter <=
                            mimo_ownership_counter + 1'b1;

                        if (chsota_ownership_grant) begin
                            chsota_last_granted_owner <= chsota_granted_owner;

                            chsota_mimo_ownership_latency_int <=
                                mimo_ownership_counter + 1'b1;

                            chsota_mimo_to_fft_latency <=
                                mimo_transition_counter + 1'b1;

                            mimo_ownership_started <= 1'b0;

                        end
                    end

                    /*
                     * FFT completion determines the end of the
                     * actual CHSOTA task.
                     *
                     * There is no fixed cycle limit.
                     */

                    if (chsota_done_int[2]) begin

                        chsota_fft_cycles <=
                            accel_counter + 1'b1;

                        chsota_fft_tiles_int <=
                            32'd32;

                        chsota_total_cycles <=
                            cycle_counter + 1'b1;

                        cycle_difference <=
                            $signed({1'b0, cycle_counter + 1'b1}) -
                            $signed({1'b0, baseline_total_cycles});

                        state <= ST_COMPLETE;

                    end

                end


                /* =================================================
                   COMPLETE
                   ================================================= */

                ST_COMPLETE: begin

                    comparison_busy <= 1'b0;
                    comparison_done <= 1'b1;
                    active_system <= SYS_COMPLETE;

`ifndef SYNTHESIS

                    $display("");
                    $display("################################################################");
                    $display("#          BASELINE vs CHSOTA OVERLAP MEASUREMENT             #");
                    $display("################################################################");

                    $display("");
                    $display("BASELINE");
                    $display("  Total cycles                : %0d",
                        baseline_total_cycles);
                    $display("  FIR cycles                  : %0d",
                        baseline_fir_cycles);
                    $display("  MIMO cycles                 : %0d",
                        baseline_mimo_cycles);
                    $display("  FFT cycles                  : %0d",
                        baseline_fft_cycles);
                    $display("  FIR -> MIMO latency         : %0d",
                        baseline_fir_to_mimo_latency);
                    $display("  MIMO -> FFT latency         : %0d",
                        baseline_mimo_to_fft_latency);
                    $display("  Full scrub #1               : %0d cycles",
                        baseline_full_scrub_1_cycles);
                    $display("  Full scrub #2               : %0d cycles",
                        baseline_full_scrub_2_cycles);

                    $display("");
                    $display("CHSOTA");
                    $display("  Total cycles                : %0d",
                        chsota_total_cycles);
                    $display("  FIR cycles                  : %0d",
                        chsota_fir_cycles);
                    $display("  MIMO cycles                 : %0d",
                        chsota_mimo_cycles);
                    $display("  FFT cycles                  : %0d",
                        chsota_fft_cycles);

                    $display("");
                    $display("SELECTIVE SCRUB");
                    $display("  FIR                         : %0d words / %0d tiles / %0d cycles",
                        chsota_fir_scrub_words_int,
                        chsota_fir_tiles_int,
                        chsota_fir_scrub_cycles);
                    $display("  MIMO                        : %0d words / %0d tiles / %0d cycles",
                        chsota_mimo_scrub_words_int,
                        chsota_mimo_tiles_int,
                        chsota_mimo_scrub_cycles);

                    $display("");
                    $display("OVERLAPPED TRANSITIONS");
                    $display("  FIR -> MIMO latency         : %0d cycles",
                        chsota_fir_to_mimo_latency);
                    $display("  MIMO -> FFT latency         : %0d cycles",
                        chsota_mimo_to_fft_latency);

                    $display("");
                    $display("OWNERSHIP");
                    $display("  Ownership grants            : %0d",
                        chsota_ownership_grant_count);
                    $display("  FIR request -> grant        : %0d cycles",
                        chsota_fir_ownership_latency);
                    $display("  MIMO request -> grant       : %0d cycles",
                        chsota_mimo_ownership_latency);

                    $display("");
                    $display("CHSOTA CONTROL");
                    $display("  CONTINUE cycles             : %0d",
                        chsota_continue_cycles);
                    $display("  FENCE cycles                : %0d",
                        chsota_fence_cycles);
                    $display("  MERGE cycles                : %0d",
                        chsota_merge_cycles);
                    $display("  SCRUB HOLD cycles           : %0d",
                        chsota_scrub_hold_cycles);

                    $display("");
                    $display("SCRUB");
                    $display("  Baseline scrubbed words     : %0d",
                        8192);
                    $display("  CHSOTA scrubbed words       : %0d",
                        chsota_fir_scrub_words +
                        chsota_mimo_scrub_words);
                    $display("  CHSOTA scrub busy cycles     : %0d",
                        chsota_scrub_busy_cycles);

                    $display("");
                    $display("CYCLE COMPARISON");
                    $display("  Baseline total              : %0d",
                        baseline_total_cycles);
                    $display("  CHSOTA total                : %0d",
                        chsota_total_cycles);
                    $display("  Cycle difference            : %0d",
                        cycle_difference);

                    if (baseline_total_cycles != 0) begin

                        $display("  Cycle reduction              : %0d cycles",
                            baseline_total_cycles -
                            chsota_total_cycles);

                        $display("  Reduction percentage         : %0f %%",
                            (
                                100.0 *
                                (
                                    baseline_total_cycles -
                                    chsota_total_cycles
                                )
                            ) /
                            baseline_total_cycles
                        );

                    end

                    $display("");
                    $display("################################################################");
                    $display("#                    MEASUREMENT COMPLETE                      #");
                    $display("################################################################");
                    $display("");

`endif

                    state <= ST_IDLE;

                end


                /* =================================================
                   DEFAULT
                   ================================================= */

                default: begin

                    state <= ST_IDLE;

                    comparison_busy <= 1'b0;
                    comparison_done <= 1'b0;
                    active_system <= SYS_IDLE;

                end

            endcase

        end
    end

endmodule
