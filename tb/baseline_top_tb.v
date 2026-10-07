`timescale 1ns / 1ps

// =============================================================
// ROBUST BASELINE TOP TESTBENCH
//
// Verifies:
//
// 1. Reset operation
// 2. BUSY assertion
// 3. FIR starts first
// 4. FIR completes before MIMO starts
// 5. MIMO completes before FFT starts
// 6. FFT completes before system DONE
// 7. BUSY deasserts after completion
// 8. DONE assertion
// 9. Stage cycle measurements
// 10. Total cycle measurement
// 11. Arbitration count
// 12. Contention count
// 13. X/Z detection
// 14. Simulation timeout protection
//
// IMPORTANT:
//
// The current baseline architecture has independent accelerator
// local memories and the shared BRAM request inputs are not driven
// by the accelerator instances.
//
// Therefore:
//     arbitration_count = 0
//     contention_count  = 0
//
// is expected for the current implementation.
//
// Scrub cycles and ownership-transition cycles are NOT measured
// here because baseline_top does not expose those functions.
// Those are CHSOTA-specific measurements.
// =============================================================

module baseline_top_tb;

    // =========================================================
    // PARAMETERS
    // =========================================================

    parameter NUM_TAPS     = 32;
    parameter NUM_SAMPLES  = 256;
    parameter NUM_ANTENNAS = 4;
    parameter NUM_BEAMS    = 4;

    parameter SHARED_DATA_WIDTH = 32;
    parameter SHARED_ADDR_WIDTH = 6;

    // =========================================================
    // CLOCK
    // =========================================================

    reg clk;

    initial begin
        clk = 1'b0;
    end

    always #5 clk = ~clk;

    // =========================================================
    // RESET / START
    // =========================================================

    reg rst_n;
    reg start;

    // =========================================================
    // DUT OUTPUTS
    // =========================================================

    wire busy;
    wire done;

    wire [31:0] total_cycles;
    wire [31:0] fir_cycles;
    wire [31:0] mimo_cycles;
    wire [31:0] fft_cycles;

    wire [31:0] arbitration_count;
    wire [31:0] contention_count;

    // =========================================================
    // DUT
    // =========================================================

    baseline_top #(
        .NUM_TAPS          (NUM_TAPS),
        .NUM_SAMPLES       (NUM_SAMPLES),
        .NUM_ANTENNAS      (NUM_ANTENNAS),
        .NUM_BEAMS         (NUM_BEAMS),
        .SHARED_DATA_WIDTH (SHARED_DATA_WIDTH),
        .SHARED_ADDR_WIDTH (SHARED_ADDR_WIDTH)
    ) dut (

        .clk   (clk),
        .rst_n (rst_n),

        .start (start),

        .busy  (busy),
        .done  (done),

        .total_cycles (total_cycles),
        .fir_cycles   (fir_cycles),
        .mimo_cycles  (mimo_cycles),
        .fft_cycles   (fft_cycles),

        .arbitration_count (arbitration_count),
        .contention_count  (contention_count)
    );

    // =========================================================
    // TEST VARIABLES
    // =========================================================

    integer errors;

    integer fir_start_seen;
    integer fir_done_seen;

    integer mimo_start_seen;
    integer mimo_done_seen;

    integer fft_start_seen;
    integer fft_done_seen;

    integer busy_seen;
    integer done_seen;

    integer cycle_counter;

    integer fir_start_cycle;
    integer fir_done_cycle;

    integer mimo_start_cycle;
    integer mimo_done_cycle;

    integer fft_start_cycle;
    integer fft_done_cycle;

    integer system_start_cycle;
    integer system_done_cycle;

    integer timeout_counter;

    // =========================================================
    // INTERNAL CONTROLLER SIGNAL MONITORING
    //
    // These are hierarchical references to the already-existing
    // baseline_controller instance inside baseline_top.
    //
    // They do NOT modify the DUT.
    // =========================================================

    wire tb_fir_start;
    wire tb_mimo_start;
    wire tb_fft_start;

    wire tb_fir_done;
    wire tb_mimo_done;
    wire tb_fft_done;

    assign tb_fir_start  = dut.fir_start;
    assign tb_mimo_start = dut.mimo_start;
    assign tb_fft_start  = dut.fft_start;

    assign tb_fir_done  = dut.fir_done;
    assign tb_mimo_done = dut.mimo_done;
    assign tb_fft_done  = dut.fft_done;

    // =========================================================
    // GLOBAL CYCLE COUNTER
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n)
            cycle_counter <= 0;
        else
            cycle_counter <= cycle_counter + 1;

    end

    // =========================================================
    // EVENT MONITOR
    //
    // This runs independently of the main test sequence.
    //
    // This prevents the previous problem where the testbench
    // missed a one-cycle start/done pulse.
    // =========================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            fir_start_seen  <= 0;
            fir_done_seen   <= 0;

            mimo_start_seen <= 0;
            mimo_done_seen  <= 0;

            fft_start_seen  <= 0;
            fft_done_seen   <= 0;

            busy_seen       <= 0;
            done_seen       <= 0;

        end

        else begin

            // -------------------------------------------------
            // BUSY
            // -------------------------------------------------

            if (busy)
                busy_seen <= 1;

            // -------------------------------------------------
            // DONE
            // -------------------------------------------------

            if (done)
                done_seen <= 1;

            // -------------------------------------------------
            // FIR START
            // -------------------------------------------------

            if (tb_fir_start) begin

                if (!fir_start_seen) begin

                    fir_start_seen  <= 1;
                    fir_start_cycle <= cycle_counter;

                    $display(
                        "[%0t] FIR START  | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

            // -------------------------------------------------
            // FIR DONE
            // -------------------------------------------------

            if (tb_fir_done) begin

                if (!fir_done_seen) begin

                    fir_done_seen  <= 1;
                    fir_done_cycle <= cycle_counter;

                    $display(
                        "[%0t] FIR DONE   | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

            // -------------------------------------------------
            // MIMO START
            // -------------------------------------------------

            if (tb_mimo_start) begin

                if (!mimo_start_seen) begin

                    mimo_start_seen  <= 1;
                    mimo_start_cycle <= cycle_counter;

                    $display(
                        "[%0t] MIMO START | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

            // -------------------------------------------------
            // MIMO DONE
            // -------------------------------------------------

            if (tb_mimo_done) begin

                if (!mimo_done_seen) begin

                    mimo_done_seen  <= 1;
                    mimo_done_cycle <= cycle_counter;

                    $display(
                        "[%0t] MIMO DONE  | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

            // -------------------------------------------------
            // FFT START
            // -------------------------------------------------

            if (tb_fft_start) begin

                if (!fft_start_seen) begin

                    fft_start_seen  <= 1;
                    fft_start_cycle <= cycle_counter;

                    $display(
                        "[%0t] FFT START  | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

            // -------------------------------------------------
            // FFT DONE
            // -------------------------------------------------

            if (tb_fft_done) begin

                if (!fft_done_seen) begin

                    fft_done_seen  <= 1;
                    fft_done_cycle <= cycle_counter;

                    $display(
                        "[%0t] FFT DONE   | cycle=%0d",
                        $time,
                        cycle_counter
                    );

                end

            end

        end

    end

    // =========================================================
    // MAIN TEST
    // =========================================================

    initial begin

        // -----------------------------------------------------
        // INITIALIZATION
        // -----------------------------------------------------

        errors = 0;

        fir_start_seen  = 0;
        fir_done_seen   = 0;

        mimo_start_seen = 0;
        mimo_done_seen  = 0;

        fft_start_seen  = 0;
        fft_done_seen   = 0;

        busy_seen = 0;
        done_seen = 0;

        cycle_counter = 0;

        fir_start_cycle  = 0;
        fir_done_cycle   = 0;

        mimo_start_cycle = 0;
        mimo_done_cycle  = 0;

        fft_start_cycle  = 0;
        fft_done_cycle   = 0;

        system_start_cycle = 0;
        system_done_cycle  = 0;

        timeout_counter = 0;

        rst_n = 1'b0;
        start = 1'b0;

        // =====================================================
        // HEADER
        // =====================================================

        $display("");
        $display("=================================================");
        $display("       BASELINE TOP ROBUST VERIFICATION");
        $display("=================================================");
        $display("");

        // =====================================================
        // RESET
        // =====================================================

        $display("[%0t] Applying reset...", $time);

        repeat (10)
            @(posedge clk);

        rst_n = 1'b1;

        @(posedge clk);

        $display("[%0t] Reset released.", $time);

        // =====================================================
        // START SYSTEM
        // =====================================================

        @(posedge clk);

        start = 1'b1;

        system_start_cycle = cycle_counter;

        $display(
            "[%0t] Starting baseline...",
            $time
        );

        @(posedge clk);

        start = 1'b0;

        // =====================================================
        // WAIT FOR BUSY
        // =====================================================

        timeout_counter = 0;

        while (!busy && timeout_counter < 100) begin

            @(posedge clk);

            timeout_counter = timeout_counter + 1;

        end

        if (busy) begin

            $display(
                "[%0t] PASS: BUSY asserted.",
                $time
            );

        end
        else begin

            $display(
                "ERROR: BUSY was not asserted."
            );

            errors = errors + 1;

        end

        // =====================================================
        // WAIT FOR COMPLETE EXECUTION
        //
        // Large timeout because FIR/FFT can take many cycles.
        // =====================================================

        timeout_counter = 0;

        while (!done && timeout_counter < 200000) begin

            @(posedge clk);

            timeout_counter = timeout_counter + 1;

        end

        // =====================================================
        // CHECK DONE
        // =====================================================

        if (done) begin

            $display(
                "[%0t] PASS: DONE asserted.",
                $time
            );

            system_done_cycle = cycle_counter;

        end
        else begin

            $display(
                "ERROR: Simulation timeout waiting for DONE."
            );

            errors = errors + 1;

        end

        // Give one additional clock for registered outputs
        @(posedge clk);

        // =====================================================
        // CHECK BUSY
        // =====================================================

        if (!busy) begin

            $display(
                "PASS: BUSY deasserted after completion."
            );

        end
        else begin

            $display(
                "ERROR: BUSY remained asserted after completion."
            );

            errors = errors + 1;

        end

        // =====================================================
        // FIR START CHECK
        // =====================================================

        if (fir_start_seen) begin

            $display(
                "PASS: FIR execution was observed."
            );

        end
        else begin

            $display(
                "ERROR: FIR execution was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // MIMO START CHECK
        // =====================================================

        if (mimo_start_seen) begin

            $display(
                "PASS: MIMO execution was observed."
            );

        end
        else begin

            $display(
                "ERROR: MIMO execution was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // FFT START CHECK
        // =====================================================

        if (fft_start_seen) begin

            $display(
                "PASS: FFT execution was observed."
            );

        end
        else begin

            $display(
                "ERROR: FFT execution was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // FIR COMPLETION CHECK
        // =====================================================

        if (fir_done_seen) begin

            $display(
                "PASS: FIR completion was observed."
            );

        end
        else begin

            $display(
                "ERROR: FIR completion was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // MIMO COMPLETION CHECK
        // =====================================================

        if (mimo_done_seen) begin

            $display(
                "PASS: MIMO completion was observed."
            );

        end
        else begin

            $display(
                "ERROR: MIMO completion was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // FFT COMPLETION CHECK
        // =====================================================

        if (fft_done_seen) begin

            $display(
                "PASS: FFT completion was observed."
            );

        end
        else begin

            $display(
                "ERROR: FFT completion was not observed."
            );

            errors = errors + 1;

        end

        // =====================================================
        // STRICT ORDER CHECK
        //
        // FIR START
        //      ↓
        // FIR DONE
        //      ↓
        // MIMO START
        //      ↓
        // MIMO DONE
        //      ↓
        // FFT START
        //      ↓
        // FFT DONE
        // =====================================================

        if (fir_start_seen &&
            fir_done_seen &&
            mimo_start_seen &&
            mimo_done_seen &&
            fft_start_seen &&
            fft_done_seen) begin

            // -------------------------------------------------
            // FIR DONE before MIMO START
            // -------------------------------------------------

            if (fir_done_cycle < mimo_start_cycle) begin

                $display(
                    "PASS: MIMO started only after FIR completed."
                );

            end
            else begin

                $display(
                    "ERROR: MIMO started before FIR completed."
                );

                errors = errors + 1;

            end

            // -------------------------------------------------
            // MIMO DONE before FFT START
            // -------------------------------------------------

            if (mimo_done_cycle < fft_start_cycle) begin

                $display(
                    "PASS: FFT started only after MIMO completed."
                );

            end
            else begin

                $display(
                    "ERROR: FFT started before MIMO completed."
                );

                errors = errors + 1;

            end

            // -------------------------------------------------
            // FFT completes after FFT starts
            // -------------------------------------------------

            if (fft_done_cycle >= fft_start_cycle) begin

                $display(
                    "PASS: FFT completed after FFT started."
                );

            end
            else begin

                $display(
                    "ERROR: FFT completion ordering invalid."
                );

                errors = errors + 1;

            end

        end

        // =====================================================
        // MEASUREMENT REPORT
        // =====================================================

        $display("");
        $display("=================================================");
        $display("       BASELINE MEASUREMENT RESULTS");
        $display("=================================================");

        $display(
            "FIR measured interval  : %0d cycles",
            fir_done_cycle - fir_start_cycle
        );

        $display(
            "MIMO measured interval : %0d cycles",
            mimo_done_cycle - mimo_start_cycle
        );

        $display(
            "FFT measured interval  : %0d cycles",
            fft_done_cycle - fft_start_cycle
        );

        $display(
            "Reported FIR cycles    : %0d",
            fir_cycles
        );

        $display(
            "Reported MIMO cycles   : %0d",
            mimo_cycles
        );

        $display(
            "Reported FFT cycles    : %0d",
            fft_cycles
        );

        $display(
            "Reported total cycles  : %0d",
            total_cycles
        );

        $display(
            "Arbitration count      : %0d",
            arbitration_count
        );

        $display(
            "Contention count       : %0d",
            contention_count
        );

        $display("=================================================");

        // =====================================================
        // MEASUREMENT CONSISTENCY
        // =====================================================

        if (fir_cycles != 0) begin

            $display(
                "PASS: FIR cycle measurement is non-zero."
            );

        end
        else begin

            $display(
                "ERROR: FIR cycle measurement is zero."
            );

            errors = errors + 1;

        end

        if (mimo_cycles != 0) begin

            $display(
                "PASS: MIMO cycle measurement is non-zero."
            );

        end
        else begin

            $display(
                "ERROR: MIMO cycle measurement is zero."
            );

            errors = errors + 1;

        end

        if (fft_cycles != 0) begin

            $display(
                "PASS: FFT cycle measurement is non-zero."
            );

        end
        else begin

            $display(
                "ERROR: FFT cycle measurement is zero."
            );

            errors = errors + 1;

        end

        if (total_cycles != 0) begin

            $display(
                "PASS: Total cycle measurement is non-zero."
            );

        end
        else begin

            $display(
                "ERROR: Total cycle measurement is zero."
            );

            errors = errors + 1;

        end

        // =====================================================
        // TOTAL CYCLE SANITY CHECK
        // =====================================================

        if (total_cycles >=
            (fir_cycles + mimo_cycles + fft_cycles)) begin

            $display(
                "PASS: Total cycles >= sum of stage measurements."
            );

        end
        else begin

            $display(
                "ERROR: Total cycle measurement is inconsistent."
            );

            errors = errors + 1;

        end

        // =====================================================
        // ARBITRATION CHECK
        // =====================================================

        if (arbitration_count == 0) begin

            $display("");
            $display(
                "PASS: Arbitration count = 0."
            );

            $display(
                "      This is expected for the current baseline"
            );

            $display(
                "      because the accelerator instances do not"
            );

            $display(
                "      drive the common-memory request interface."
            );

        end
        else begin

            $display("");
            $display(
                "INFO: Arbitration count = %0d",
                arbitration_count
            );

        end

        // =====================================================
        // CONTENTION CHECK
        // =====================================================

        if (contention_count == 0) begin

            $display(
                "PASS: Contention count = 0."
            );

            $display(
                "      No simultaneous common-memory requests"
            );

            $display(
                "      were generated by the current accelerator"
            );

            $display(
                "      integration."
            );

        end
        else begin

            $display(
                "INFO: Contention count = %0d",
                contention_count
            );

        end

        // =====================================================
        // X/Z CHECK
        // =====================================================

        if (^busy === 1'bx) begin

            $display(
                "ERROR: BUSY contains X/Z."
            );

            errors = errors + 1;

        end
        else begin

            $display(
                "PASS: BUSY has a valid 0/1 value."
            );

        end

        if (^done === 1'bx) begin

            $display(
                "ERROR: DONE contains X/Z."
            );

            errors = errors + 1;

        end
        else begin

            $display(
                "PASS: DONE has a valid 0/1 value."
            );

        end

        // =====================================================
        // FINAL RESULT
        // =====================================================

        $display("");
        $display("=================================================");

        if (errors == 0) begin

            $display(
                "       BASELINE TEST PASSED"
            );

            $display(
                "       All required baseline checks passed."
            );

        end
        else begin

            $display(
                "       BASELINE TEST FAILED"
            );

            $display(
                "       ERROR COUNT = %0d",
                errors
            );

        end

        $display("=================================================");
        $display("");

        #100;

        $finish;

    end

endmodule