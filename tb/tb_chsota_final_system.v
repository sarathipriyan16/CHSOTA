`timescale 1ns / 1ps

// ============================================================================
// CHSOTA FINAL SYSTEM - ROBUST VERIFICATION TESTBENCH
//
// Accelerator mapping:
//
//   accelerator_start[0] = MIMO
//   accelerator_start[1] = FIR
//   accelerator_start[2] = FFT
//
// Verification:
//
//   1. Reset / idle
//   2. Ownership grant
//   3. Ownership denial
//   4. Secure scrub
//   5. MIMO
//   6. FIR
//   7. FFT
//   8. Simultaneous accelerator request
//   9. Shared memory read
//  10. Ownership metadata read
//
// Notes:
//
// - No "break" statement is used.
// - Large timeout is intentional.
// - FFT timeout is set above 56k cycles because the supplied FFT
//   architecture requires approximately 56k+ cycles.
// - Synchronous memory reads are given an additional clock.
// ============================================================================

module tb_chsota_final_system;

    // =========================================================================
    // PARAMETERS
    // =========================================================================

    parameter integer NUM_ACCELERATORS = 3;
    parameter integer ADDR_WIDTH       = 6;
    parameter integer DATA_WIDTH       = 32;
    parameter integer OWNER_WIDTH      = 2;

    parameter integer CLK_PERIOD_NS    = 10;

    // -------------------------------------------------------------------------
    // Timeouts
    //
    // FFT:
    // 11 stages x 1024 butterflies x approximately 5 FSM states
    // = approximately 56320 cycles.
    //
    // Give substantial margin.
    // -------------------------------------------------------------------------

    parameter integer OWNERSHIP_TIMEOUT = 100;
    parameter integer SCRUB_TIMEOUT     = 1000;
    parameter integer MIMO_TIMEOUT      = 1000;
    parameter integer FIR_TIMEOUT       = 50000;
    parameter integer FFT_TIMEOUT       = 100000;
    parameter integer SIM_TIMEOUT       = 1000;

    // =========================================================================
    // CLOCK / RESET
    // =========================================================================

    reg clk;
    reg rst_n;

    initial begin
        clk = 1'b0;
    end

    always #(CLK_PERIOD_NS/2) clk = ~clk;

    // =========================================================================
    // ACCELERATOR CONTROL
    // =========================================================================

    reg [2:0] accelerator_start;

    wire [2:0] accelerator_busy;
    wire [2:0] accelerator_done;

    // =========================================================================
    // SCRUB
    // =========================================================================

    reg scrub_start;
    reg [ADDR_WIDTH-1:0] scrub_start_addr;
    reg [ADDR_WIDTH-1:0] scrub_length;

    wire scrub_busy;
    wire scrub_done;

    // =========================================================================
    // OWNERSHIP
    // =========================================================================

    reg ownership_request;
    reg [ADDR_WIDTH-1:0] ownership_request_addr;

    reg [OWNER_WIDTH-1:0] current_owner;
    reg [OWNER_WIDTH-1:0] requested_owner;

    reg memory_available;

    wire ownership_grant;
    wire [OWNER_WIDTH-1:0] granted_owner;

    // =========================================================================
    // CTHR
    // =========================================================================

    wire continue_mode;
    wire merge_mode;
    wire fence_mode;
    wire scrub_hold;

    // =========================================================================
    // MIMO
    // =========================================================================

    reg mimo_sample_write_enable;
    reg [1:0] mimo_sample_antenna;
    reg [31:0] mimo_sample_data;

    reg mimo_weight_write_enable;
    reg [1:0] mimo_weight_beam;
    reg [1:0] mimo_weight_antenna;
    reg [31:0] mimo_weight_data;

    reg mimo_output_read_enable;
    reg [1:0] mimo_output_beam;

    wire [31:0] mimo_output_data;

    // =========================================================================
    // FIR
    // =========================================================================

    reg fir_sample_write_enable;
    reg [11:0] fir_sample_write_address;
    reg signed [31:0] fir_sample_write_data;

    reg fir_coefficient_write_enable;
    reg [9:0] fir_coefficient_write_address;
    reg signed [31:0] fir_coefficient_write_data;

    reg fir_output_read_enable;
    reg [11:0] fir_output_read_address;

    wire signed [63:0] fir_output_read_data;

    // =========================================================================
    // FFT
    // =========================================================================

    reg [3:0] fft_input_symbol;
    reg [10:0] fft_input_sample;
    reg [31:0] fft_input_data;
    reg fft_input_write_enable;

    reg [3:0] fft_output_symbol;
    reg [10:0] fft_output_sample;
    reg fft_output_read_enable;

    wire [31:0] fft_output_data;

    reg fft_ifft_enable;

    // =========================================================================
    // SHARED MEMORY
    // =========================================================================

    reg memory_read_enable;
    reg [ADDR_WIDTH-1:0] memory_read_addr;

    wire [DATA_WIDTH-1:0] memory_read_data;

    // =========================================================================
    // METADATA
    // =========================================================================

    reg metadata_read_enable;
    reg [ADDR_WIDTH-1:0] metadata_read_addr;

    wire [OWNER_WIDTH-1:0] metadata_read_owner;

    // =========================================================================
    // DUT
    // =========================================================================

    chsota_final_system #(

        .NUM_ACCELERATORS(NUM_ACCELERATORS),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .OWNER_WIDTH(OWNER_WIDTH)

    ) dut (

        .clk(clk),
        .rst_n(rst_n),

        // Accelerator control
        .accelerator_start(accelerator_start),
        .accelerator_busy(accelerator_busy),
        .accelerator_done(accelerator_done),

        // Scrub
        .scrub_start(scrub_start),
        .scrub_start_addr(scrub_start_addr),
        .scrub_length(scrub_length),
        .scrub_busy(scrub_busy),
        .scrub_done(scrub_done),

        // Ownership
        .ownership_request(ownership_request),
        .ownership_request_addr(ownership_request_addr),
        .current_owner(current_owner),
        .requested_owner(requested_owner),
        .memory_available(memory_available),
        .ownership_grant(ownership_grant),
        .granted_owner(granted_owner),

        // CTHR
        .continue_mode(continue_mode),
        .merge_mode(merge_mode),
        .fence_mode(fence_mode),
        .scrub_hold(scrub_hold),

        // MIMO
        .mimo_sample_write_enable(mimo_sample_write_enable),
        .mimo_sample_antenna(mimo_sample_antenna),
        .mimo_sample_data(mimo_sample_data),

        .mimo_weight_write_enable(mimo_weight_write_enable),
        .mimo_weight_beam(mimo_weight_beam),
        .mimo_weight_antenna(mimo_weight_antenna),
        .mimo_weight_data(mimo_weight_data),

        .mimo_output_read_enable(mimo_output_read_enable),
        .mimo_output_beam(mimo_output_beam),
        .mimo_output_data(mimo_output_data),

        // FIR
        .fir_sample_write_enable(fir_sample_write_enable),
        .fir_sample_write_address(fir_sample_write_address),
        .fir_sample_write_data(fir_sample_write_data),

        .fir_coefficient_write_enable(fir_coefficient_write_enable),
        .fir_coefficient_write_address(fir_coefficient_write_address),
        .fir_coefficient_write_data(fir_coefficient_write_data),

        .fir_output_read_enable(fir_output_read_enable),
        .fir_output_read_address(fir_output_read_address),
        .fir_output_read_data(fir_output_read_data),

        // FFT
        .fft_input_symbol(fft_input_symbol),
        .fft_input_sample(fft_input_sample),
        .fft_input_data(fft_input_data),
        .fft_input_write_enable(fft_input_write_enable),

        .fft_output_symbol(fft_output_symbol),
        .fft_output_sample(fft_output_sample),
        .fft_output_read_enable(fft_output_read_enable),
        .fft_output_data(fft_output_data),

        .fft_ifft_enable(fft_ifft_enable),

        // Shared memory
        .memory_read_enable(memory_read_enable),
        .memory_read_addr(memory_read_addr),
        .memory_read_data(memory_read_data),

        // Metadata
        .metadata_read_enable(metadata_read_enable),
        .metadata_read_addr(metadata_read_addr),
        .metadata_read_owner(metadata_read_owner)

    );

    // =========================================================================
    // TEST COUNTERS
    // =========================================================================

    integer total_tests;
    integer passed_tests;
    integer failed_tests;

    integer cycle_count;
    integer start_cycle;
    integer measured_latency;

    // =========================================================================
    // TASK: DEFAULT SIGNALS
    // =========================================================================

    task initialize_signals;
    begin

        accelerator_start = 3'b000;

        scrub_start      = 1'b0;
        scrub_start_addr = {ADDR_WIDTH{1'b0}};
        scrub_length     = {ADDR_WIDTH{1'b0}};

        ownership_request     = 1'b0;
        ownership_request_addr = {ADDR_WIDTH{1'b0}};

        current_owner  = {OWNER_WIDTH{1'b0}};
        requested_owner = {OWNER_WIDTH{1'b0}};

        memory_available = 1'b1;

        // MIMO
        mimo_sample_write_enable = 1'b0;
        mimo_sample_antenna      = 2'd0;
        mimo_sample_data         = 32'd0;

        mimo_weight_write_enable = 1'b0;
        mimo_weight_beam         = 2'd0;
        mimo_weight_antenna      = 2'd0;
        mimo_weight_data         = 32'd0;

        mimo_output_read_enable = 1'b0;
        mimo_output_beam        = 2'd0;

        // FIR
        fir_sample_write_enable = 1'b0;
        fir_sample_write_address = 12'd0;
        fir_sample_write_data = 32'd0;

        fir_coefficient_write_enable = 1'b0;
        fir_coefficient_write_address = 10'd0;
        fir_coefficient_write_data = 32'd0;

        fir_output_read_enable = 1'b0;
        fir_output_read_address = 12'd0;

        // FFT
        fft_input_symbol = 4'd0;
        fft_input_sample = 11'd0;
        fft_input_data = 32'd0;
        fft_input_write_enable = 1'b0;

        fft_output_symbol = 4'd0;
        fft_output_sample = 11'd0;
        fft_output_read_enable = 1'b0;

        fft_ifft_enable = 1'b0;

        // Shared memory
        memory_read_enable = 1'b0;
        memory_read_addr = 6'd0;

        // Metadata
        metadata_read_enable = 1'b0;
        metadata_read_addr = 6'd0;

    end
    endtask

    // =========================================================================
    // TASK: RESET
    // =========================================================================

    task reset_dut;
    begin

        accelerator_start = 3'b000;
        scrub_start = 1'b0;
        ownership_request = 1'b0;

        rst_n = 1'b0;

        repeat (10) @(posedge clk);

        rst_n = 1'b1;

        repeat (5) @(posedge clk);

    end
    endtask

    // =========================================================================
    // TASK: ONE-CYCLE PULSE
    // =========================================================================

    task clear_pulses;
    begin

        accelerator_start = 3'b000;

        scrub_start = 1'b0;

        ownership_request = 1'b0;

        mimo_sample_write_enable = 1'b0;
        mimo_weight_write_enable = 1'b0;
        mimo_output_read_enable = 1'b0;

        fir_sample_write_enable = 1'b0;
        fir_coefficient_write_enable = 1'b0;
        fir_output_read_enable = 1'b0;

        fft_input_write_enable = 1'b0;
        fft_output_read_enable = 1'b0;

        memory_read_enable = 1'b0;
        metadata_read_enable = 1'b0;

    end
    endtask

    // =========================================================================
    // TEST 1: RESET / IDLE
    // =========================================================================

    task test_idle;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 1: RESET / IDLE");
        $display("--------------------------------------------------------------");

        reset_dut;

        if ((accelerator_busy == 3'b000) &&
            (accelerator_done == 3'b000)) begin

            $display("[PASS] Idle state after reset");
            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Accelerator not idle after reset");
            $display("       busy = %b", accelerator_busy);
            $display("       done = %b", accelerator_done);

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // TEST 2: OWNERSHIP GRANT
    // =========================================================================

    task test_ownership_grant;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 2: OWNERSHIP GRANT");
        $display("--------------------------------------------------------------");

        reset_dut;

        current_owner = 2'd0;
        requested_owner = 2'd1;
        ownership_request_addr = 6'd10;
        memory_available = 1'b1;

        @(posedge clk);

        ownership_request = 1'b1;

        start_cycle = 0;

        while ((!ownership_grant) &&
               (start_cycle < OWNERSHIP_TIMEOUT)) begin

            @(posedge clk);
            start_cycle = start_cycle + 1;

        end

        ownership_request = 1'b0;

        if (ownership_grant) begin

            $display("[PASS] Ownership granted in %0d cycles",
                     start_cycle);

            $display("       Granted owner = %0d",
                     granted_owner);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Ownership grant timeout");
            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // TEST 3: OWNERSHIP DENIAL
    // =========================================================================

    task test_ownership_denial;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 3: OWNERSHIP DENIAL");
        $display("--------------------------------------------------------------");

        reset_dut;

        current_owner = 2'd0;
        requested_owner = 2'd1;
        ownership_request_addr = 6'd10;

        memory_available = 1'b0;

        @(posedge clk);

        ownership_request = 1'b1;

        repeat (10) @(posedge clk);

        ownership_request = 1'b0;

        if (!ownership_grant) begin

            $display("[PASS] Ownership correctly denied when memory unavailable");
            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Ownership incorrectly granted");
            failed_tests = failed_tests + 1;

        end

        memory_available = 1'b1;

    end
    endtask

    // =========================================================================
    // TEST 4: SCRUB
    // =========================================================================

    task test_scrub;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 4: SECURE SCRUB");
        $display("--------------------------------------------------------------");

        reset_dut;

        scrub_start_addr = 6'd0;

        // Scrub 16 memory locations.
        scrub_length = 6'd16;

        @(posedge clk);

        scrub_start = 1'b1;

        @(posedge clk);

        scrub_start = 1'b0;

        cycle_count = 0;

        while ((!scrub_done) &&
               (cycle_count < SCRUB_TIMEOUT)) begin

            @(posedge clk);
            cycle_count = cycle_count + 1;

        end

        if (scrub_done) begin

            measured_latency = cycle_count;

            $display("[PASS] Scrub completed in %0d cycles",
                     measured_latency);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Scrub timeout after %0d cycles",
                     SCRUB_TIMEOUT);

            $display("       scrub_busy = %b",
                     scrub_busy);

            $display("       scrub_hold = %b",
                     scrub_hold);

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // MIMO MEMORY INITIALIZATION
    // =========================================================================

    task write_mimo_data;
        integer a;
        integer b;
    begin

        // Samples
        for (a = 0; a < 4; a = a + 1) begin

            @(posedge clk);

            mimo_sample_antenna = a[1:0];
            mimo_sample_data =
                {16'h0100 + a, 16'h0000};

            mimo_sample_write_enable = 1'b1;

        end

        @(posedge clk);
        mimo_sample_write_enable = 1'b0;

        // Weights
        for (b = 0; b < 4; b = b + 1) begin

            for (a = 0; a < 4; a = a + 1) begin

                @(posedge clk);

                mimo_weight_beam = b[1:0];
                mimo_weight_antenna = a[1:0];

                // Unity-like fixed-point weight.
                mimo_weight_data =
                    {16'h0100,16'h0000};

                mimo_weight_write_enable = 1'b1;

            end

        end

        @(posedge clk);
        mimo_weight_write_enable = 1'b0;

    end
    endtask

    // =========================================================================
    // TEST 5: MIMO
    // =========================================================================

    task test_mimo;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 5: MIMO ACCELERATOR");
        $display("--------------------------------------------------------------");

        reset_dut;

        write_mimo_data;

        @(posedge clk);

        accelerator_start[0] = 1'b1;

        @(posedge clk);

        accelerator_start[0] = 1'b0;

        cycle_count = 0;

        while ((!accelerator_done[0]) &&
               (cycle_count < MIMO_TIMEOUT)) begin

            @(posedge clk);
            cycle_count = cycle_count + 1;

        end

        if (accelerator_done[0]) begin

            measured_latency = cycle_count;

            $display("[PASS] MIMO completed in %0d cycles",
                     measured_latency);

            // Give synchronous output memory one cycle.
            @(posedge clk);

            mimo_output_beam = 2'd0;
            mimo_output_read_enable = 1'b1;

            @(posedge clk);

            mimo_output_read_enable = 1'b0;

            $display("       MIMO output = %h",
                     mimo_output_data);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] MIMO timeout after %0d cycles",
                     MIMO_TIMEOUT);

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // FIR MEMORY INITIALIZATION
    //
    // 256 samples
    // 32 coefficients
    // =========================================================================

    task write_fir_data;
        integer i;
        integer k;
    begin

        // ---------------------------------------------------------
        // Samples
        // ---------------------------------------------------------

        for (i = 0; i < 256; i = i + 1) begin

            @(posedge clk);

            fir_sample_write_address = i[11:0];

            // Deterministic signed sample pattern.
            fir_sample_write_data =
                $signed(i);

            fir_sample_write_enable = 1'b1;

        end

        @(posedge clk);

        fir_sample_write_enable = 1'b0;

        // ---------------------------------------------------------
        // Coefficients
        // ---------------------------------------------------------

        for (k = 0; k < 32; k = k + 1) begin

            @(posedge clk);

            fir_coefficient_write_address = k[9:0];

            // Simple deterministic coefficient.
            //
            // coefficient[0] = 1.0 in Q16.16
            // remaining coefficients are smaller.
            if (k == 0)
                fir_coefficient_write_data = 32'sh00010000;
            else
                fir_coefficient_write_data = 32'sh00001000;

            fir_coefficient_write_enable = 1'b1;

        end

        @(posedge clk);

        fir_coefficient_write_enable = 1'b0;

    end
    endtask

    // =========================================================================
    // TEST 6: FIR
    // =========================================================================

    task test_fir;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 6: FIR ACCELERATOR");
        $display("--------------------------------------------------------------");

        reset_dut;

        write_fir_data;

        // Allow BRAM write activity to settle.
        repeat (4) @(posedge clk);

        accelerator_start[1] = 1'b1;

        @(posedge clk);

        accelerator_start[1] = 1'b0;

        cycle_count = 0;

        while ((!accelerator_done[1]) &&
               (cycle_count < FIR_TIMEOUT)) begin

            @(posedge clk);
            cycle_count = cycle_count + 1;

        end

        if (accelerator_done[1]) begin

            measured_latency = cycle_count;

            $display("[PASS] FIR completed in %0d cycles",
                     measured_latency);

            // Synchronous output BRAM read.
            fir_output_read_address = 12'd0;

            @(posedge clk);

            fir_output_read_enable = 1'b1;

            @(posedge clk);

            fir_output_read_enable = 1'b0;

            @(posedge clk);

            $display("       FIR output = %h",
                     fir_output_read_data);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] FIR timeout after %0d cycles",
                     FIR_TIMEOUT);

            $display("       FIR busy = %b",
                     accelerator_busy[1]);

            $display("       FIR done = %b",
                     accelerator_done[1]);

            $display("       FIR output = %h",
                     fir_output_read_data);

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // FFT INPUT INITIALIZATION
    //
    // The FFT supplied by you is a 1024-point FFT.
    //
    // 11 stages x 1024 butterflies.
    //
    // Input format:
    //
    // [31:16] = Real
    // [15:0]  = Imaginary
    // =========================================================================

    task write_fft_data;
        integer i;
    begin

        fft_input_symbol = 4'd0;

        fft_ifft_enable = 1'b0;

        for (i = 0; i < 1024; i = i + 1) begin

            @(posedge clk);

            fft_input_sample = i[10:0];

            // Deterministic impulse input:
            //
            // x[0] = 1.0
            // x[n] = 0 otherwise
            //
            // This is particularly useful because an ideal FFT of an
            // impulse produces a constant spectrum.

            if (i == 0)
                fft_input_data = 32'h7FFF0000;
            else
                fft_input_data = 32'h00000000;

            fft_input_write_enable = 1'b1;

        end

        @(posedge clk);

        fft_input_write_enable = 1'b0;

        repeat (4) @(posedge clk);

    end
    endtask

    // =========================================================================
    // TEST 7: FFT
    // =========================================================================

    task test_fft;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 7: FFT ACCELERATOR");
        $display("--------------------------------------------------------------");

        reset_dut;

        write_fft_data;

        $display("       FFT input frame written");
        $display("       Starting 1024-point FFT...");

        @(posedge clk);

        accelerator_start[2] = 1'b1;

        @(posedge clk);

        accelerator_start[2] = 1'b0;

        cycle_count = 0;

        while ((!accelerator_done[2]) &&
               (cycle_count < FFT_TIMEOUT)) begin

            @(posedge clk);
            cycle_count = cycle_count + 1;

        end

        if (accelerator_done[2]) begin

            measured_latency = cycle_count;

            $display("[PASS] FFT completed in %0d cycles",
                     measured_latency);

            // -----------------------------------------------------
            // Read FFT output sample 0.
            // -----------------------------------------------------

            fft_output_symbol = 4'd0;
            fft_output_sample = 11'd0;

            @(posedge clk);

            fft_output_read_enable = 1'b1;

            @(posedge clk);

            fft_output_read_enable = 1'b0;

            @(posedge clk);

            $display("       FFT output = %h",
                     fft_output_data);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] FFT timeout after %0d cycles",
                     FFT_TIMEOUT);

            $display("       FFT busy = %b",
                     accelerator_busy[2]);

            $display("       FFT done = %b",
                     accelerator_done[2]);

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // TEST 8: SIMULTANEOUS ACCELERATOR START
    // =========================================================================

    task test_simultaneous;
        integer i;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 8: SIMULTANEOUS ACCELERATOR START");
        $display("--------------------------------------------------------------");

        reset_dut;

        // Do not wait for the accelerators to finish.
        // This test verifies that simultaneous requests do not
        // create X/Z propagation or illegal control states.

        @(posedge clk);

        accelerator_start = 3'b111;

        @(posedge clk);

        accelerator_start = 3'b000;

        for (i = 0; i < 20; i = i + 1) begin

            @(posedge clk);

            $display("       cycle=%0d busy=%b done=%b",
                     i + 1,
                     accelerator_busy,
                     accelerator_done);

        end

        if ((^accelerator_busy !== 1'bx) &&
            (^accelerator_done !== 1'bx)) begin

            $display("[PASS] Simultaneous accelerator request handled without X-state");

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] X-state detected during simultaneous request");

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // TEST 9: SHARED MEMORY READ
    // =========================================================================

    task test_memory_read;
        integer i;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 9: SHARED MEMORY READ");
        $display("--------------------------------------------------------------");

        reset_dut;

        // Attempt to read address 0.
        memory_read_addr = 6'd0;

        @(posedge clk);

        memory_read_enable = 1'b1;

        @(posedge clk);

        memory_read_enable = 1'b0;

        // Give synchronous memory time to respond.
        repeat (2) @(posedge clk);

        if (^memory_read_data !== 1'bx) begin

            $display("[PASS] Shared memory read = %h",
                     memory_read_data);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Shared memory read returned X");

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // TEST 10: OWNERSHIP METADATA READ
    // =========================================================================

    task test_metadata_read;
    begin

        total_tests = total_tests + 1;

        $display("");
        $display("--------------------------------------------------------------");
        $display("TEST 10: OWNERSHIP METADATA READ");
        $display("--------------------------------------------------------------");

        reset_dut;

        metadata_read_addr = 6'd0;

        @(posedge clk);

        metadata_read_enable = 1'b1;

        @(posedge clk);

        metadata_read_enable = 1'b0;

        repeat (2) @(posedge clk);

        if (^metadata_read_owner !== 1'bx) begin

            $display("[PASS] Metadata read returned owner = %0d",
                     metadata_read_owner);

            passed_tests = passed_tests + 1;

        end
        else begin

            $display("[FAIL] Metadata read returned X");

            failed_tests = failed_tests + 1;

        end

    end
    endtask

    // =========================================================================
    // MAIN TEST SEQUENCE
    // =========================================================================

    initial begin

        total_tests  = 0;
        passed_tests = 0;
        failed_tests = 0;

        rst_n = 1'b0;

        initialize_signals;

        $display("");
        $display("==============================================================");
        $display(" CHSOTA FINAL SYSTEM ROBUST VERIFICATION STARTED");
        $display("==============================================================");

        // ---------------------------------------------------------
        // Execute tests
        // ---------------------------------------------------------

        test_idle;

        test_ownership_grant;

        test_ownership_denial;

        test_scrub;

        test_mimo;

        test_fir;

        test_fft;

        test_simultaneous;

        test_memory_read;

        test_metadata_read;

        // ---------------------------------------------------------
        // Final report
        // ---------------------------------------------------------

        $display("");
        $display("==============================================================");
        $display(" CHSOTA VERIFICATION RESULTS");
        $display("==============================================================");

        $display("Total tests   : %0d", total_tests);
        $display("Passed tests  : %0d", passed_tests);
        $display("Failed tests  : %0d", failed_tests);

        $display("");
        $display("CTHR Status");
        $display("------------------");

        $display("continue_mode = %b", continue_mode);
        $display("merge_mode    = %b", merge_mode);
        $display("fence_mode    = %b", fence_mode);
        $display("scrub_hold    = %b", scrub_hold);

        $display("");

        if (failed_tests == 0) begin

            $display("==============================================================");
            $display(" RESULT: ALL TESTS PASSED");
            $display("==============================================================");

        end
        else begin

            $display("==============================================================");
            $display(" RESULT: SOME TESTS FAILED");
            $display("==============================================================");

        end

        #100;

        $finish;

    end

endmodule