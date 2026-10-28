#include "xil_printf.h"
#include "xil_io.h"
#include "xil_types.h"
#include "sleep.h"

#define CHSOTA_BASEADDR  0x40001000U

/* Existing AXI register map - DO NOT CHANGE RTL */

#define REG_CONTROL              0x00U
#define REG_STATUS               0x04U
#define REG_ACTIVE               0x08U

#define REG_BASE_TOTAL           0x0CU
#define REG_BASE_FIR             0x10U
#define REG_BASE_MIMO            0x14U
#define REG_BASE_FFT             0x18U
#define REG_BASE_ARBITRATION     0x1CU
#define REG_BASE_CONTENTION      0x20U

#define REG_CHSOTA_TOTAL         0x24U
#define REG_CHSOTA_FIR           0x28U
#define REG_CHSOTA_MIMO          0x2CU
#define REG_CHSOTA_FFT           0x30U
#define REG_CHSOTA_SCRUB         0x34U
#define REG_CHSOTA_GRANTS        0x38U
#define REG_CHSOTA_CONTINUE      0x3CU

#define START_COMMAND            0x00000001U


/* ------------------------------------------------------------
   Print percentage with two decimal places.
   No floating-point printf is required.
   ------------------------------------------------------------ */
static void print_percentage(const char *label,
                             u32 numerator,
                             u32 denominator)
{
    u64 scaled;

    if (denominator == 0U)
    {
        xil_printf("%sN/A\r\n", label);
        return;
    }

    scaled = ((u64)numerator * 10000ULL) /
             (u64)denominator;

    xil_printf("%s%u.%02u%%\r\n",
               label,
               (u32)(scaled / 100ULL),
               (u32)(scaled % 100ULL));
}


/* ------------------------------------------------------------
   Print speedup with two decimal places.
   ------------------------------------------------------------ */
static void print_speedup(const char *label,
                          u32 baseline,
                          u32 chsota)
{
    u64 scaled;

    if (chsota == 0U)
    {
        xil_printf("%sN/A\r\n", label);
        return;
    }

    scaled = ((u64)baseline * 100ULL) /
             (u64)chsota;

    xil_printf("%s%u.%02uX\r\n",
               label,
               (u32)(scaled / 100ULL),
               (u32)(scaled % 100ULL));
}


/* ------------------------------------------------------------
   Print accelerator activity share.
   ------------------------------------------------------------ */
static void print_share(const char *label,
                        u32 cycles,
                        u32 total)
{
    print_percentage(label, cycles, total);
}


int main(void)
{
    u32 status;
    u32 active;

    /* --------------------------------------------------------
       Existing BASELINE measurements
       -------------------------------------------------------- */
    u32 baseline_total;
    u32 baseline_fir;
    u32 baseline_mimo;
    u32 baseline_fft;
    u32 baseline_arbitration;
    u32 baseline_contention;

    /* --------------------------------------------------------
       Existing CHSOTA measurements
       -------------------------------------------------------- */
    u32 chsota_total;
    u32 chsota_fir;
    u32 chsota_mimo;
    u32 chsota_fft;
    u32 chsota_scrub;
    u32 chsota_grants;
    u32 chsota_continue;

    /* --------------------------------------------------------
       Derived software measurements
       -------------------------------------------------------- */
    u32 cycle_difference_abs;
    u32 cycle_saving;
    u32 baseline_scrub_words;
    u32 chsota_scrub_cycles;
    u32 accelerator_cycle_sum_baseline;
    u32 accelerator_cycle_sum_chsota;

    int32_t signed_cycle_difference;


    xil_printf("\r\n");
    xil_printf("################################################################\r\n");
    xil_printf("#          CHSOTA PERFORMANCE MEASUREMENT                     #\r\n");
    xil_printf("################################################################\r\n");

    xil_printf("\r\n");
    xil_printf("AXI Base Address           : 0x%08X\r\n",
               CHSOTA_BASEADDR);


    /* ============================================================
       INITIAL HARDWARE CHECK
       ============================================================ */

    status = Xil_In32(CHSOTA_BASEADDR + REG_STATUS);
    active = Xil_In32(CHSOTA_BASEADDR + REG_ACTIVE);

    xil_printf("\r\n");
    xil_printf("INITIAL HARDWARE STATUS\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    xil_printf("STATUS Register            : 0x%08X\r\n",
               status);

    xil_printf("Comparison Busy            : %u\r\n",
               status & 0x01U);

    xil_printf("Comparison Done            : %u\r\n",
               (status >> 1) & 0x01U);

    xil_printf("Active System              : %u\r\n",
               active & 0x03U);


    /* ============================================================
       START HARDWARE
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("STARTING BASELINE vs CHSOTA COMPARISON\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    Xil_Out32(CHSOTA_BASEADDR + REG_CONTROL,
              START_COMMAND);


    /* ============================================================
       WAIT UNTIL HARDWARE COMPLETES
       No fixed cycle limit is imposed.
       ============================================================ */

    do
    {
        status = Xil_In32(CHSOTA_BASEADDR + REG_STATUS);

    } while ((status & 0x02U) == 0U);


    xil_printf("\r\n");
    xil_printf("Hardware comparison completed.\r\n");


    /* ============================================================
       READ EXISTING AXI MEASUREMENTS
       ============================================================ */

    baseline_total =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_TOTAL);

    baseline_fir =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_FIR);

    baseline_mimo =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_MIMO);

    baseline_fft =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_FFT);

    baseline_arbitration =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_ARBITRATION);

    baseline_contention =
        Xil_In32(CHSOTA_BASEADDR + REG_BASE_CONTENTION);


    chsota_total =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_TOTAL);

    chsota_fir =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_FIR);

    chsota_mimo =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_MIMO);

    chsota_fft =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_FFT);

    chsota_scrub =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_SCRUB);

    chsota_grants =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_GRANTS);

    chsota_continue =
        Xil_In32(CHSOTA_BASEADDR + REG_CHSOTA_CONTINUE);


    /* ============================================================
       DERIVED VALUES
       ============================================================ */

    if (baseline_total >= chsota_total)
    {
        cycle_saving = baseline_total - chsota_total;
        signed_cycle_difference =
            (int32_t)cycle_saving;
    }
    else
    {
        cycle_saving = chsota_total - baseline_total;
        signed_cycle_difference =
            -(int32_t)cycle_saving;
    }

    cycle_difference_abs = cycle_saving;

    /*
     * Baseline performs two full 4096-word scrubs.
     * This value is derivable from the existing project architecture.
     */
    baseline_scrub_words = 8192U;

    /*
     * CHSOTA scrub cycles are already directly exposed.
     */
    chsota_scrub_cycles = chsota_scrub;

    accelerator_cycle_sum_baseline =
        baseline_fir +
        baseline_mimo +
        baseline_fft;

    accelerator_cycle_sum_chsota =
        chsota_fir +
        chsota_mimo +
        chsota_fft;


    /* ============================================================
       BASELINE RESULTS
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("################################################################\r\n");
    xil_printf("#                         BASELINE                            #\r\n");
    xil_printf("################################################################\r\n");

    xil_printf("Total Cycles              : %u\r\n",
               baseline_total);

    xil_printf("FIR Cycles                : %u\r\n",
               baseline_fir);

    xil_printf("MIMO Cycles               : %u\r\n",
               baseline_mimo);

    xil_printf("FFT Cycles                : %u\r\n",
               baseline_fft);

    xil_printf("FIR + MIMO + FFT          : %u\r\n",
               accelerator_cycle_sum_baseline);

    xil_printf("Arbitration Count         : %u\r\n",
               baseline_arbitration);

    xil_printf("Contention Count          : %u\r\n",
               baseline_contention);


    /* ============================================================
       BASELINE DERIVED METRICS
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("BASELINE ACTIVITY\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    print_share("FIR Cycle Share            : ",
                baseline_fir,
                baseline_total);

    print_share("MIMO Cycle Share           : ",
                baseline_mimo,
                baseline_total);

    print_share("FFT Cycle Share            : ",
                baseline_fft,
                baseline_total);

    xil_printf("Full BRAM Scrub Words      : %u\r\n",
               baseline_scrub_words);

    print_percentage("Contention / Arbitration   : ",
                     baseline_contention,
                     baseline_arbitration);


    /* ============================================================
       CHSOTA RESULTS
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("################################################################\r\n");
    xil_printf("#                           CHSOTA                            #\r\n");
    xil_printf("################################################################\r\n");

    xil_printf("Total Cycles              : %u\r\n",
               chsota_total);

    xil_printf("FIR Cycles                : %u\r\n",
               chsota_fir);

    xil_printf("MIMO Cycles               : %u\r\n",
               chsota_mimo);

    xil_printf("FFT Cycles                : %u\r\n",
               chsota_fft);

    xil_printf("FIR + MIMO + FFT          : %u\r\n",
               accelerator_cycle_sum_chsota);

    xil_printf("Scrub Busy Cycles         : %u\r\n",
               chsota_scrub);

    xil_printf("Ownership Grants          : %u\r\n",
               chsota_grants);

    xil_printf("Continue Mode Cycles      : %u\r\n",
               chsota_continue);


    /* ============================================================
       CHSOTA ACTIVITY
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("CHSOTA ACTIVITY\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    print_share("FIR Cycle Share            : ",
                chsota_fir,
                chsota_total);

    print_share("MIMO Cycle Share           : ",
                chsota_mimo,
                chsota_total);

    print_share("FFT Cycle Share            : ",
                chsota_fft,
                chsota_total);

    print_percentage("Scrub Cycle Share          : ",
                     chsota_scrub,
                     chsota_total);

    print_percentage("Continue Cycle Share       : ",
                     chsota_continue,
                     chsota_total);


    /* ============================================================
       PERFORMANCE COMPARISON
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("################################################################\r\n");
    xil_printf("#                    PERFORMANCE COMPARISON                   #\r\n");
    xil_printf("################################################################\r\n");

    xil_printf("Baseline Total             : %u\r\n",
               baseline_total);

    xil_printf("CHSOTA Total               : %u\r\n",
               chsota_total);

    xil_printf("Cycle Difference           : %d\r\n",
               signed_cycle_difference);

    xil_printf("Absolute Cycle Saving      : %u\r\n",
               cycle_difference_abs);

    print_percentage("Cycle Reduction            : ",
                     cycle_saving,
                     baseline_total);

    print_speedup("Speedup                    : ",
                  baseline_total,
                  chsota_total);


    /* ============================================================
       SCRUB COMPARISON
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("SCRUB COMPARISON\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    xil_printf("Baseline Scrub Words       : %u\r\n",
               baseline_scrub_words);

    xil_printf("CHSOTA Scrub Busy Cycles   : %u\r\n",
               chsota_scrub_cycles);

    /*
     * The existing AXI interface exposes CHSOTA scrub BUSY CYCLES,
     * not CHSOTA scrub WORDS.
     *
     * Therefore no unsupported CHSOTA scrub-word value is printed.
     */

    print_percentage("CHSOTA Scrub Cycle Share   : ",
                     chsota_scrub_cycles,
                     chsota_total);


    /* ============================================================
       ARBITRATION / CONTENTION
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("RESOURCE CONTENTION\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    xil_printf("Baseline Arbitration       : %u\r\n",
               baseline_arbitration);

    xil_printf("Baseline Contention        : %u\r\n",
               baseline_contention);

    print_percentage("Contention Rate            : ",
                     baseline_contention,
                     baseline_arbitration);


    /* ============================================================
       OWNERSHIP
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("OWNERSHIP ACTIVITY\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    xil_printf("Ownership Grants           : %u\r\n",
               chsota_grants);


    /* ============================================================
       FINAL STATUS
       ============================================================ */

    status = Xil_In32(CHSOTA_BASEADDR + REG_STATUS);
    active = Xil_In32(CHSOTA_BASEADDR + REG_ACTIVE);

    xil_printf("\r\n");
    xil_printf("FINAL HARDWARE STATUS\r\n");
    xil_printf("------------------------------------------------------------\r\n");

    xil_printf("STATUS Register            : 0x%08X\r\n",
               status);

    xil_printf("Comparison Busy            : %u\r\n",
               status & 0x01U);

    xil_printf("Comparison Done            : %u\r\n",
               (status >> 1) & 0x01U);

    xil_printf("Active System              : %u\r\n",
               active & 0x03U);


    /* ============================================================
       FINAL SUMMARY
       ============================================================ */

    xil_printf("\r\n");
    xil_printf("################################################################\r\n");
    xil_printf("#                         FINAL SUMMARY                       #\r\n");
    xil_printf("################################################################\r\n");

    xil_printf("BASELINE TOTAL             : %u cycles\r\n",
               baseline_total);

    xil_printf("CHSOTA TOTAL               : %u cycles\r\n",
               chsota_total);

    print_speedup("SPEEDUP                    : ",
                  baseline_total,
                  chsota_total);

    print_percentage("TOTAL CYCLE REDUCTION      : ",
                     cycle_saving,
                     baseline_total);

    xil_printf("CHSOTA SCRUB BUSY          : %u cycles\r\n",
               chsota_scrub);

    xil_printf("CHSOTA OWNERSHIP GRANTS    : %u\r\n",
               chsota_grants);

    xil_printf("CHSOTA CONTINUE CYCLES     : %u\r\n",
               chsota_continue);

    xil_printf("BASELINE ARBITRATIONS      : %u\r\n",
               baseline_arbitration);

    xil_printf("BASELINE CONTENTIONS       : %u\r\n",
               baseline_contention);

    xil_printf("################################################################\r\n");
    xil_printf("#                    MEASUREMENT COMPLETE                     #\r\n");
    xil_printf("################################################################\r\n");


    while (1)
    {
        sleep(1);
    }

    return 0;
}