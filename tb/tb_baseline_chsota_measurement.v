`timescale 1ns / 1ps

module tb_baseline_chsota_measurement;

    // ============================================================
    // PARAMETERS
    // ============================================================

    localparam integer NUM_TAPS          = 32;
    localparam integer NUM_SAMPLES       = 256;
    localparam integer NUM_ANTENNAS      = 4;
    localparam integer NUM_BEAMS         = 4;

    localparam integer SHARED_DATA_WIDTH = 32;
    localparam integer SHARED_ADDR_WIDTH = 12;

    localparam integer OWNER_WIDTH       = 2;
    localparam integer TILE_SIZE         = 64;

    localparam integer TIMEOUT_CYCLES    = 5000000;


    // ============================================================
    // CLOCK / RESET
    // ============================================================

    reg clk;
    reg rst_n;

    initial begin
        clk = 1'b0;

        forever #5 clk = ~clk;
    end


    // ============================================================
    // SYSTEM START
    // ============================================================

    reg start;


    // ============================================================
    // TOP-LEVEL STATUS
    // ============================================================

    wire comparison_busy;
    wire comparison_done;

    wire [1:0] active_system;


    // ============================================================
    // BASELINE MEASUREMENTS
    // ============================================================

    wire [31:0]
        baseline_total_cycles;

    wire [31:0]
        baseline_fir_cycles;

    wire [31:0]
        baseline_mimo_cycles;

    wire [31:0]
        baseline_fft_cycles;

    wire [31:0]
        baseline_arbitration_count;

    wire [31:0]
        baseline_contention_count;


    // ============================================================
    // CHSOTA MEASUREMENTS
    // ============================================================

    wire [31:0]
        chsota_total_cycles;

    wire [31:0]
        chsota_fir_cycles;

    wire [31:0]
        chsota_mimo_cycles;

    wire [31:0]
        chsota_fft_cycles;

    wire [31:0]
        chsota_scrub_busy_cycles;

    wire [31:0]
        chsota_ownership_grant_count;

    wire [31:0]
        chsota_continue_cycles;

    wire [31:0]
        chsota_merge_cycles;

    wire [31:0]
        chsota_fence_cycles;

    wire [31:0]
        chsota_scrub_hold_cycles;

    wire signed [32:0]
        cycle_difference;


    // ============================================================
    // CHSOTA LIVE STATUS
    // ============================================================

    wire [2:0]
        chsota_accelerator_busy;

    wire [2:0]
        chsota_accelerator_done;

    wire
        chsota_scrub_busy;

    wire
        chsota_scrub_done;

    wire
        chsota_ownership_grant;

    wire [OWNER_WIDTH-1:0]
        chsota_granted_owner;

    wire
        chsota_continue_mode;

    wire
        chsota_merge_mode;

    wire
        chsota_fence_mode;

    wire
        chsota_scrub_hold;


    // ============================================================
    // EVENT MEASUREMENT REGISTERS
    // ============================================================

    integer sim_cycle;

    integer timeout_counter;

    integer fir_done_cycle;
    integer mimo_done_cycle;

    integer mimo_start_cycle;
    integer fft_start_cycle;

    integer scrub1_start_cycle;
    integer scrub1_done_cycle;

    integer scrub2_start_cycle;
    integer scrub2_done_cycle;

    integer ownership1_cycle;
    integer ownership2_cycle;

    integer continue_first_cycle;
    integer merge_first_cycle;
    integer fence_first_cycle;
    integer hold_first_cycle;

    reg previous_scrub_busy;
    reg previous_scrub_done;

    reg previous_ownership_grant;

    reg [2:0]
        previous_accelerator_busy;

    reg [2:0]
        previous_accelerator_done;

    reg previous_continue_mode;
    reg previous_merge_mode;
    reg previous_fence_mode;
    reg previous_scrub_hold;


    // ============================================================
    // ACTIVE SYSTEM ENCODING
    // ============================================================

    localparam SYS_IDLE     = 2'b00;
    localparam SYS_BASELINE = 2'b01;
    localparam SYS_CHSOTA   = 2'b10;
    localparam SYS_COMPLETE = 2'b11;


    // ============================================================
    // DUT
    // ============================================================

    baseline_chsota_comparison_top #(

        .NUM_TAPS(
            NUM_TAPS
        ),

        .NUM_SAMPLES(
            NUM_SAMPLES
        ),

        .NUM_ANTENNAS(
            NUM_ANTENNAS
        ),

        .NUM_BEAMS(
            NUM_BEAMS
        ),

        .SHARED_DATA_WIDTH(
            SHARED_DATA_WIDTH
        ),

        .SHARED_ADDR_WIDTH(
            SHARED_ADDR_WIDTH
        ),

        .OWNER_WIDTH(
            OWNER_WIDTH
        ),

        .TILE_SIZE(
            TILE_SIZE
        )

    )
    dut (

        .clk(
            clk
        ),

        .rst_n(
            rst_n
        ),

        .start(
            start
        ),

        .comparison_busy(
            comparison_busy
        ),

        .comparison_done(
            comparison_done
        ),

        .active_system(
            active_system
        ),

        // --------------------------------------------------------
        // BASELINE
        // --------------------------------------------------------

        .baseline_total_cycles(
            baseline_total_cycles
        ),

        .baseline_fir_cycles(
            baseline_fir_cycles
        ),

        .baseline_mimo_cycles(
            baseline_mimo_cycles
        ),

        .baseline_fft_cycles(
            baseline_fft_cycles
        ),

        .baseline_arbitration_count(
            baseline_arbitration_count
        ),

        .baseline_contention_count(
            baseline_contention_count
        ),

        // --------------------------------------------------------
        // CHSOTA
        // --------------------------------------------------------

        .chsota_total_cycles(
            chsota_total_cycles
        ),

        .chsota_fir_cycles(
            chsota_fir_cycles
        ),

        .chsota_mimo_cycles(
            chsota_mimo_cycles
        ),

        .chsota_fft_cycles(
            chsota_fft_cycles
        ),

        .chsota_scrub_busy_cycles(
            chsota_scrub_busy_cycles
        ),

        .chsota_ownership_grant_count(
            chsota_ownership_grant_count
        ),

        .chsota_continue_cycles(
            chsota_continue_cycles
        ),

        .chsota_merge_cycles(
            chsota_merge_cycles
        ),

        .chsota_fence_cycles(
            chsota_fence_cycles
        ),

        .chsota_scrub_hold_cycles(
            chsota_scrub_hold_cycles
        ),

        .cycle_difference(
            cycle_difference
        ),

        // --------------------------------------------------------
        // LIVE CHSOTA STATUS
        // --------------------------------------------------------

        .chsota_accelerator_busy(
            chsota_accelerator_busy
        ),

        .chsota_accelerator_done(
            chsota_accelerator_done
        ),

        .chsota_scrub_busy(
            chsota_scrub_busy
        ),

        .chsota_scrub_done(
            chsota_scrub_done
        ),

        .chsota_ownership_grant(
            chsota_ownership_grant
        ),

        .chsota_granted_owner(
            chsota_granted_owner
        ),

        .chsota_continue_mode(
            chsota_continue_mode
        ),

        .chsota_merge_mode(
            chsota_merge_mode
        ),

        .chsota_fence_mode(
            chsota_fence_mode
        ),

        .chsota_scrub_hold(
            chsota_scrub_hold
        )

    );


    // ============================================================
    // CYCLE COUNTER
    // ============================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            sim_cycle <= 0;

        end

        else begin

            sim_cycle <=
                sim_cycle + 1;

        end

    end


    // ============================================================
    // LIVE EVENT MONITOR
    // ============================================================

    always @(posedge clk) begin

        if (!rst_n) begin

            previous_scrub_busy <= 1'b0;

            previous_scrub_done <= 1'b0;

            previous_ownership_grant <= 1'b0;

            previous_accelerator_busy <= 3'b000;

            previous_accelerator_done <= 3'b000;

            previous_continue_mode <= 1'b0;

            previous_merge_mode <= 1'b0;

            previous_fence_mode <= 1'b0;

            previous_scrub_hold <= 1'b0;

        end

        else begin

            // ====================================================
            // ACCELERATOR DONE EVENTS
            // ====================================================

            if (
                !previous_accelerator_done[1] &&
                chsota_accelerator_done[1]
            ) begin

                fir_done_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CHSOTA: FIR DONE at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            if (
                !previous_accelerator_done[0] &&
                chsota_accelerator_done[0]
            ) begin

                mimo_done_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CHSOTA: MIMO DONE at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            if (
                !previous_accelerator_done[2] &&
                chsota_accelerator_done[2]
            ) begin

                $display(
                    "[%0t] CHSOTA: FFT DONE at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // ACCELERATOR START EVENTS
            // ====================================================

            if (
                !previous_accelerator_busy[0] &&
                chsota_accelerator_busy[0]
            ) begin

                mimo_start_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CHSOTA: MIMO START at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            if (
                !previous_accelerator_busy[1] &&
                chsota_accelerator_busy[1]
            ) begin

                $display(
                    "[%0t] CHSOTA: FIR START at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            if (
                !previous_accelerator_busy[2] &&
                chsota_accelerator_busy[2]
            ) begin

                fft_start_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CHSOTA: FFT START at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // SELECTIVE SCRUB START
            // ====================================================

            if (
                !previous_scrub_busy &&
                chsota_scrub_busy
            ) begin

                if (
                    fir_done_cycle != 0 &&
                    scrub1_done_cycle == 0
                ) begin

                    scrub1_start_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: SELECTIVE SCRUB #1 START at cycle %0d",
                        $time,
                        sim_cycle
                    );

                end

                else begin

                    scrub2_start_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: SELECTIVE SCRUB #2 START at cycle %0d",
                        $time,
                        sim_cycle
                    );

                end

            end


            // ====================================================
            // SELECTIVE SCRUB DONE
            // ====================================================

            if (
                !previous_scrub_done &&
                chsota_scrub_done
            ) begin

                if (
                    scrub1_done_cycle == 0
                ) begin

                    scrub1_done_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: SELECTIVE SCRUB #1 DONE at cycle %0d",
                        $time,
                        sim_cycle
                    );

                end

                else begin

                    scrub2_done_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: SELECTIVE SCRUB #2 DONE at cycle %0d",
                        $time,
                        sim_cycle
                    );

                end

            end


            // ====================================================
            // OWNERSHIP GRANT
            // ====================================================

            if (
                !previous_ownership_grant &&
                chsota_ownership_grant
            ) begin

                if (ownership1_cycle == 0) begin

                    ownership1_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: OWNERSHIP GRANT #1 at cycle %0d owner=%0d",
                        $time,
                        sim_cycle,
                        chsota_granted_owner
                    );

                end

                else begin

                    ownership2_cycle <=
                        sim_cycle;

                    $display(
                        "[%0t] CHSOTA: OWNERSHIP GRANT #2 at cycle %0d owner=%0d",
                        $time,
                        sim_cycle,
                        chsota_granted_owner
                    );

                end

            end


            // ====================================================
            // CTHR CONTINUE
            // ====================================================

            if (
                !previous_continue_mode &&
                chsota_continue_mode
            ) begin

                continue_first_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CTHR: CONTINUE MODE ENTERED at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // CTHR MERGE
            // ====================================================

            if (
                !previous_merge_mode &&
                chsota_merge_mode
            ) begin

                merge_first_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CTHR: MERGE MODE ENTERED at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // CTHR FENCE
            // ====================================================

            if (
                !previous_fence_mode &&
                chsota_fence_mode
            ) begin

                fence_first_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CTHR: FENCE MODE ENTERED at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // SCRUB HOLD
            // ====================================================

            if (
                !previous_scrub_hold &&
                chsota_scrub_hold
            ) begin

                hold_first_cycle <=
                    sim_cycle;

                $display(
                    "[%0t] CTHR: SCRUB HOLD ENTERED at cycle %0d",
                    $time,
                    sim_cycle
                );

            end


            // ====================================================
            // SAVE PREVIOUS STATUS
            // ====================================================

            previous_scrub_busy <=
                chsota_scrub_busy;

            previous_scrub_done <=
                chsota_scrub_done;

            previous_ownership_grant <=
                chsota_ownership_grant;

            previous_accelerator_busy <=
                chsota_accelerator_busy;

            previous_accelerator_done <=
                chsota_accelerator_done;

            previous_continue_mode <=
                chsota_continue_mode;

            previous_merge_mode <=
                chsota_merge_mode;

            previous_fence_mode <=
                chsota_fence_mode;

            previous_scrub_hold <=
                chsota_scrub_hold;

        end

    end


    // ============================================================
    // MAIN TEST
    // ============================================================

    initial begin

        // --------------------------------------------------------
        // INITIAL VALUES
        // --------------------------------------------------------

        start = 1'b0;

        rst_n = 1'b0;

        timeout_counter = 0;

        fir_done_cycle = 0;
        mimo_done_cycle = 0;

        mimo_start_cycle = 0;
        fft_start_cycle = 0;

        scrub1_start_cycle = 0;
        scrub1_done_cycle = 0;

        scrub2_start_cycle = 0;
        scrub2_done_cycle = 0;

        ownership1_cycle = 0;
        ownership2_cycle = 0;

        continue_first_cycle = 0;
        merge_first_cycle = 0;
        fence_first_cycle = 0;
        hold_first_cycle = 0;


        // --------------------------------------------------------
        // RESET
        // --------------------------------------------------------

        repeat (10)
            @(posedge clk);

        rst_n = 1'b1;

        $display("");
        $display("============================================================");
        $display("RESET RELEASED");
        $display("============================================================");
        $display("");


        // --------------------------------------------------------
        // START COMPLETE BASELINE vs CHSOTA TEST
        // --------------------------------------------------------

        @(negedge clk);

        start = 1'b1;

        $display("");
        $display("============================================================");
        $display("STARTING BASELINE vs CHSOTA WHOLE-SYSTEM TEST");
        $display("============================================================");
        $display("");


        @(negedge clk);

        start = 1'b0;


        // --------------------------------------------------------
        // WAIT FOR COMPLETE
        // --------------------------------------------------------

        while (!comparison_done) begin

            @(posedge clk);

            timeout_counter =
                timeout_counter + 1;

            if (
                timeout_counter >=
                TIMEOUT_CYCLES
            ) begin

                $display("");
                $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
                $display("ERROR: WHOLE-SYSTEM SIMULATION TIMEOUT");
                $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
                $display("");

                $finish;

            end

        end


        // --------------------------------------------------------
        // ALLOW FINAL REGISTER UPDATES
        // --------------------------------------------------------

        repeat (5)
            @(posedge clk);


        // ========================================================
        // FINAL MEASUREMENT
        // ========================================================

        $display("");
        $display("");
        $display("################################################################");
        $display("#                                                              #");
        $display("#          BASELINE vs CHSOTA WHOLE-SYSTEM RESULT             #");
        $display("#                                                              #");
        $display("################################################################");


        // ========================================================
        // BASELINE
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("BASELINE");
        $display("------------------------------------------------------------");

        $display(
            "Total Cycles              : %0d",
            baseline_total_cycles
        );

        $display(
            "FIR Cycles                : %0d",
            baseline_fir_cycles
        );

        $display(
            "MIMO Cycles               : %0d",
            baseline_mimo_cycles
        );

        $display(
            "FFT Cycles                : %0d",
            baseline_fft_cycles
        );

        $display(
            "Arbitration Count         : %0d",
            baseline_arbitration_count
        );

        $display(
            "Contention Count          : %0d",
            baseline_contention_count
        );


        // ========================================================
        // CHSOTA
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("CHSOTA");
        $display("------------------------------------------------------------");

        $display(
            "Total Cycles              : %0d",
            chsota_total_cycles
        );

        $display(
            "FIR Cycles                : %0d",
            chsota_fir_cycles
        );

        $display(
            "MIMO Cycles               : %0d",
            chsota_mimo_cycles
        );

        $display(
            "FFT Cycles                : %0d",
            chsota_fft_cycles
        );


        // ========================================================
        // SCRUB
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("CHSOTA SCRUB");
        $display("------------------------------------------------------------");

        $display(
            "Scrub Busy Cycles         : %0d",
            chsota_scrub_busy_cycles
        );

        $display(
            "Scrub #1 start cycle      : %0d",
            scrub1_start_cycle
        );

        $display(
            "Scrub #1 done cycle       : %0d",
            scrub1_done_cycle
        );

        $display(
            "Scrub #2 start cycle      : %0d",
            scrub2_start_cycle
        );

        $display(
            "Scrub #2 done cycle       : %0d",
            scrub2_done_cycle
        );


        // ========================================================
        // OWNERSHIP
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("OWNERSHIP");
        $display("------------------------------------------------------------");

        $display(
            "Ownership Grants          : %0d",
            chsota_ownership_grant_count
        );

        $display(
            "Ownership Grant #1 cycle  : %0d",
            ownership1_cycle
        );

        $display(
            "Ownership Grant #2 cycle  : %0d",
            ownership2_cycle
        );

        $display(
            "Last Granted Owner        : %0d",
            chsota_granted_owner
        );


        // ========================================================
        // TRANSITION LATENCIES
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("TRANSITION LATENCY");
        $display("------------------------------------------------------------");

        if (
            fir_done_cycle != 0 &&
            mimo_start_cycle != 0
        ) begin

            $display(
                "FIR DONE -> MIMO START    : %0d cycles",
                mimo_start_cycle -
                fir_done_cycle
            );

        end
        else begin

            $display(
                "FIR DONE -> MIMO START    : NOT OBSERVED"
            );

        end


        if (
            mimo_done_cycle != 0 &&
            fft_start_cycle != 0
        ) begin

            $display(
                "MIMO DONE -> FFT START    : %0d cycles",
                fft_start_cycle -
                mimo_done_cycle
            );

        end
        else begin

            $display(
                "MIMO DONE -> FFT START    : NOT OBSERVED"
            );

        end


        // ========================================================
        // CTHR
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("CTHR");
        $display("------------------------------------------------------------");

        $display(
            "Continue Mode Cycles      : %0d",
            chsota_continue_cycles
        );

        $display(
            "Merge Mode Cycles         : %0d",
            chsota_merge_cycles
        );

        $display(
            "Fence Mode Cycles         : %0d",
            chsota_fence_cycles
        );

        $display(
            "Scrub Hold Cycles         : %0d",
            chsota_scrub_hold_cycles
        );


        // ========================================================
        // CYCLE COMPARISON
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("CYCLE COMPARISON");
        $display("------------------------------------------------------------");

        $display(
            "Baseline Total            : %0d",
            baseline_total_cycles
        );

        $display(
            "CHSOTA Total              : %0d",
            chsota_total_cycles
        );

        $display(
            "Cycle Difference          : %0d",
            cycle_difference
        );


        // ========================================================
        // EFFICIENCY
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("EFFICIENCY");
        $display("------------------------------------------------------------");

        if (
            baseline_total_cycles != 0
        ) begin

            $display(
                "Cycles Saved              : %0d",
                baseline_total_cycles -
                chsota_total_cycles
            );

            $display(
                "CHSOTA Cycle Reduction    : %0.2f%%",
                (
                    100.0 *
                    (
                        $itor(
                            baseline_total_cycles -
                            chsota_total_cycles
                        )
                    )
                    /
                    $itor(
                        baseline_total_cycles
                    )
                )
            );

        end
        else begin

            $display(
                "Efficiency                : N/A"
            );

        end


        // ========================================================
        // LIVE FINAL STATUS
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("FINAL CHSOTA STATUS");
        $display("------------------------------------------------------------");

        $display(
            "Accelerator Busy         : %03b",
            chsota_accelerator_busy
        );

        $display(
            "Accelerator Done         : %03b",
            chsota_accelerator_done
        );

        $display(
            "Scrub Busy               : %b",
            chsota_scrub_busy
        );

        $display(
            "Scrub Done               : %b",
            chsota_scrub_done
        );

        $display(
            "Ownership Grant          : %b",
            chsota_ownership_grant
        );

        $display(
            "Granted Owner            : %02b",
            chsota_granted_owner
        );

        $display(
            "Continue Mode            : %b",
            chsota_continue_mode
        );

        $display(
            "Merge Mode               : %b",
            chsota_merge_mode
        );

        $display(
            "Fence Mode               : %b",
            chsota_fence_mode
        );

        $display(
            "Scrub Hold               : %b",
            chsota_scrub_hold
        );


        // ========================================================
        // IMPORTANT OVERLAP CHECK
        // ========================================================

        $display("");
        $display("------------------------------------------------------------");
        $display("ACCELERATOR OVERLAP CHECK");
        $display("------------------------------------------------------------");

        if (
            mimo_start_cycle != 0 &&
            fir_done_cycle != 0
        ) begin

            if (
                mimo_start_cycle <
                scrub1_done_cycle
            ) begin

                $display(
                    "MIMO started before SCRUB #1 completed : YES"
                );

            end

            else begin

                $display(
                    "MIMO started before SCRUB #1 completed : NO"
                );

            end

        end
        else begin

            $display(
                "MIMO/SCRUB overlap                     : NOT OBSERVED"
            );

        end


        if (
            fft_start_cycle != 0 &&
            scrub2_done_cycle != 0
        ) begin

            if (
                fft_start_cycle <
                scrub2_done_cycle
            ) begin

                $display(
                    "FFT started before SCRUB #2 completed : YES"
                );

            end

            else begin

                $display(
                    "FFT started before SCRUB #2 completed : NO"
                );

            end

        end
        else begin

            $display(
                "FFT/SCRUB overlap                      : NOT OBSERVED"
            );

        end


        // ========================================================
        // END
        // ========================================================

        $display("");
        $display("################################################################");
        $display("#                    MEASUREMENT COMPLETE                     #");
        $display("################################################################");
        $display("");

        #100;

        $finish;

    end

endmodule