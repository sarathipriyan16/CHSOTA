`timescale 1ns / 1ps

module baseline_top #(

    parameter NUM_TAPS     = 32,
    parameter NUM_SAMPLES  = 256,
    parameter NUM_ANTENNAS = 4,
    parameter NUM_BEAMS    = 4,

    parameter SHARED_DATA_WIDTH = 32,
    parameter SHARED_ADDR_WIDTH = 12

)(

    input wire clk,
    input wire rst_n,

    input wire start,

    output wire busy,
    output wire done,

    output wire [31:0] total_cycles,
    output wire [31:0] fir_cycles,
    output wire [31:0] mimo_cycles,
    output wire [31:0] fft_cycles,

    output wire [31:0] arbitration_count,
    output wire [31:0] contention_count,

    output wire [31:0] fir_to_mimo_latency,
    output wire [31:0] mimo_to_fft_latency,

    output wire [31:0] full_scrub_1_cycles,
    output wire [31:0] full_scrub_2_cycles

);


    // =============================================================
    // ACCELERATOR CONTROL
    // =============================================================

    wire fir_start;
    wire fir_busy;
    wire fir_done;

    wire mimo_start;
    wire mimo_busy;
    wire mimo_done;

    wire fft_start;
    wire fft_busy;
    wire fft_done;


    // =============================================================
    // SCRUB CONTROL
    // =============================================================

    wire scrub_start;
    wire scrub_busy;
    wire scrub_done;

    wire scrub_write_enable;

    wire [
        SHARED_ADDR_WIDTH-1:0
    ] scrub_write_addr;

    wire [
        SHARED_DATA_WIDTH-1:0
    ] scrub_write_data;


    // =============================================================
    // SHARED MEMORY
    // =============================================================

    wire shared_memory_write_enable;

    wire [
        SHARED_ADDR_WIDTH-1:0
    ] shared_memory_write_addr;

    wire [
        SHARED_DATA_WIDTH-1:0
    ] shared_memory_write_data;

    wire shared_memory_read_enable;

    wire [
        SHARED_ADDR_WIDTH-1:0
    ] shared_memory_read_addr;

    wire [
        SHARED_DATA_WIDTH-1:0
    ] shared_memory_read_data;


    // =============================================================
    // CURRENT BASELINE ACCELERATORS DO NOT DIRECTLY ISSUE
    // SHARED-BRAM REQUESTS.
    // =============================================================

    wire accelerator_write_enable;
    wire [
        SHARED_ADDR_WIDTH-1:0
    ] accelerator_write_addr;

    wire [
        SHARED_DATA_WIDTH-1:0
    ] accelerator_write_data;


    assign accelerator_write_enable = 1'b0;

    assign accelerator_write_addr =
        {SHARED_ADDR_WIDTH{1'b0}};

    assign accelerator_write_data =
        {SHARED_DATA_WIDTH{1'b0}};


    // =============================================================
    // FULL SCRUB HAS PRIORITY DURING BASELINE TRANSITIONS
    // =============================================================

    assign shared_memory_write_enable =
        scrub_write_enable |
        accelerator_write_enable;


    assign shared_memory_write_addr =
        scrub_write_enable ?
        scrub_write_addr :
        accelerator_write_addr;


    assign shared_memory_write_data =
        scrub_write_enable ?
        scrub_write_data :
        accelerator_write_data;


    assign shared_memory_read_enable =
        1'b0;


    assign shared_memory_read_addr =
        {SHARED_ADDR_WIDTH{1'b0}};


    // =============================================================
    // FIR
    // =============================================================

    fir_accelerator_top #(

        .NUM_TAPS(
            NUM_TAPS
        ),

        .NUM_SAMPLES(
            NUM_SAMPLES
        )

    )
    u_fir (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            fir_start
        ),

        .busy(
            fir_busy
        ),

        .done(
            fir_done
        ),

        .sample_write_enable(
            1'b0
        ),

        .sample_write_address(
            12'd0
        ),

        .sample_write_data(
            32'd0
        ),

        .coefficient_write_enable(
            1'b0
        ),

        .coefficient_write_address(
            10'd0
        ),

        .coefficient_write_data(
            32'd0
        ),

        .output_read_enable(
            1'b0
        ),

        .output_read_address(
            12'd0
        ),

        .output_read_data()

    );


    // =============================================================
    // MIMO
    // =============================================================

    mimo_beamforming_top #(

        .NUM_ANTENNAS(
            NUM_ANTENNAS
        ),

        .NUM_BEAMS(
            NUM_BEAMS
        )

    )
    u_mimo (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            mimo_start
        ),

        .busy(
            mimo_busy
        ),

        .done(
            mimo_done
        ),

        .sample_write_enable(
            1'b0
        ),

        .sample_antenna(
            2'd0
        ),

        .sample_data(
            32'd0
        ),

        .weight_write_enable(
            1'b0
        ),

        .weight_beam(
            2'd0
        ),

        .weight_antenna(
            2'd0
        ),

        .weight_data(
            32'd0
        ),

        .output_read_enable(
            1'b0
        ),

        .output_beam(
            2'd0
        ),

        .output_data()

    );


    // =============================================================
    // FFT
    // =============================================================

    fft_accelerator u_fft (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            fft_start
        ),

        .busy(
            fft_busy
        ),

        .done(
            fft_done
        ),

        .input_symbol(
            4'd0
        ),

        .input_sample(
            11'd0
        ),

        .input_data(
            32'd0
        ),

        .input_write_enable(
            1'b0
        ),

        .output_symbol(
            4'd0
        ),

        .output_sample(
            11'd0
        ),

        .output_read_enable(
            1'b0
        ),

        .output_data(),

        .ifft_enable(
            1'b0
        )

    );


    // =============================================================
    // BASELINE FULL-BRAM SCRUBBER
    //
    // 2^12 = 4096 WORDS
    //
    // 13-bit length is required because 4096 cannot be represented
    // by a 12-bit unsigned value.
    // =============================================================

    baseline_scrub_engine #(

        .ADDR_WIDTH(
            SHARED_ADDR_WIDTH
        ),

        .DATA_WIDTH(
            SHARED_DATA_WIDTH
        ),

        .LENGTH_WIDTH(
            SHARED_ADDR_WIDTH + 1
        )

    )
    u_full_scrub (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            scrub_start
        ),

        .start_addr(
            {SHARED_ADDR_WIDTH{1'b0}}
        ),

        .length(
            {1'b1,{SHARED_ADDR_WIDTH{1'b0}}}
        ),

        .write_enable(
            scrub_write_enable
        ),

        .write_addr(
            scrub_write_addr
        ),

        .write_data(
            scrub_write_data
        ),

        .busy(
            scrub_busy
        ),

        .done(
            scrub_done
        ),

        .words_scrubbed()

    );


    // =============================================================
    // BASELINE ARBITER
    // =============================================================

    baseline_arbiter #(

        .DATA_WIDTH(
            SHARED_DATA_WIDTH
        ),

        .ADDR_WIDTH(
            SHARED_ADDR_WIDTH
        )

    )
    u_baseline_arbiter (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .accel0_write_enable(
            1'b0
        ),

        .accel0_write_addr(
            {SHARED_ADDR_WIDTH{1'b0}}
        ),

        .accel0_write_data(
            {SHARED_DATA_WIDTH{1'b0}}
        ),

        .accel1_write_enable(
            1'b0
        ),

        .accel1_write_addr(
            {SHARED_ADDR_WIDTH{1'b0}}
        ),

        .accel1_write_data(
            {SHARED_DATA_WIDTH{1'b0}}
        ),

        .accel2_write_enable(
            1'b0
        ),

        .accel2_write_addr(
            {SHARED_ADDR_WIDTH{1'b0}}
        ),

        .accel2_write_data(
            {SHARED_DATA_WIDTH{1'b0}}
        ),

        .memory_write_enable(),

        .memory_write_addr(),

        .memory_write_data(),

        .arbitration_count(
            arbitration_count
        ),

        .contention_count(
            contention_count
        )

    );


    // =============================================================
    // BASELINE SHARED BRAM
    // =============================================================

    baseline_shared_bram #(

        .DATA_WIDTH(
            SHARED_DATA_WIDTH
        ),

        .ADDR_WIDTH(
            SHARED_ADDR_WIDTH
        )

    )
    u_baseline_shared_bram (

        .clk(
            clk
        ),

        .write_enable(
            shared_memory_write_enable
        ),

        .write_addr(
            shared_memory_write_addr
        ),

        .write_data(
            shared_memory_write_data
        ),

        .read_enable(
            shared_memory_read_enable
        ),

        .read_addr(
            shared_memory_read_addr
        ),

        .read_data(
            shared_memory_read_data
        )

    );


    // =============================================================
    // BASELINE CONTROLLER
    // =============================================================

    baseline_controller u_controller (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            start
        ),

        .fir_start(
            fir_start
        ),

        .fir_done(
            fir_done
        ),

        .mimo_start(
            mimo_start
        ),

        .mimo_done(
            mimo_done
        ),

        .fft_start(
            fft_start
        ),

        .fft_done(
            fft_done
        ),

        .scrub_start(
            scrub_start
        ),

        .scrub_done(
            scrub_done
        ),

        .busy(
            busy
        ),

        .done(
            done
        ),

        .total_cycles(
            total_cycles
        ),

        .fir_cycles(
            fir_cycles
        ),

        .mimo_cycles(
            mimo_cycles
        ),

        .fft_cycles(
            fft_cycles
        ),

        .fir_to_mimo_latency(
            fir_to_mimo_latency
        ),

        .mimo_to_fft_latency(
            mimo_to_fft_latency
        ),

        .full_scrub_1_cycles(
            full_scrub_1_cycles
        ),

        .full_scrub_2_cycles(
            full_scrub_2_cycles
        )

    );

endmodule