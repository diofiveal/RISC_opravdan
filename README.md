# SCR1-BPU

Research and development of the branch predictor for a modified Syntacore SCR1 RISC-V processor (RISC оправдан).

**Status: development baseline. D0 PC[8:1] is the default in MAX. TASK-BPU-026 records 221/224 in each of four modes; TASK-BPU-027 has 32/32 directed PASS and repeat cycle measurements on RTL 145170e. Three FENCE.I failures remain. Not a certified release.**

D0 reduces generic BPU cells from 41,915 to 7,870 (81.22%). Experimental cycle comparisons show +4.874% CoreMark and +0.832% Dhrystone versus OFF at equal frequency; not official benchmark scores. Use `SCR1_BPU_TAGGED`, `SCR1_BPU_D0` (PC[9:2]), `SCR1_BPU_D0` plus `SCR1_BPU_D0_PC1`, or `SCR1_BPU_OFF` for explicit mode selection in MAX. Clean-build verification of the new default is pending. See the Russian specification.

**[Техническая спецификация BPU на русском языке](upgrades/02_branch_prediction/SPECIFICATION.md)**

## Baseline and scope

The working branch `branch-predictor` starts from the exact source tree of [integration-early-bpu-l1](https://github.com/diofiveal/RISC_opravdan/tree/integration-early-bpu-l1) at commit [67bf7c0](https://github.com/diofiveal/RISC_opravdan/commit/67bf7c01696382019b5c7ea6566baaf6cf93c510). Both original histories are retained.

Development is restricted to branch prediction and its necessary pipeline interfaces. The existing instruction cache, data cache, write buffer, memory interfaces and unrelated processor logic are preserved.

## Sources

| Component | Location |
| --- | --- |
| Branch predictor | [scr1_pipe_bpu.sv](scr1/src/core/pipeline/scr1_pipe_bpu.sv) |
| Instruction fetch | [scr1_pipe_ifu.sv](scr1/src/core/pipeline/scr1_pipe_ifu.sv) |
| Execution | [scr1_pipe_exu.sv](scr1/src/core/pipeline/scr1_pipe_exu.sv) |
| Pipeline integration | [scr1_pipe_top.sv](scr1/src/core/pipeline/scr1_pipe_top.sv) |
| Instruction cache | [scr1_icache_top.sv](scr1/src/top/scr1_icache_top.sv) |
| Data cache | [scr1_dcache_top.sv](scr1/src/top/scr1_dcache_top.sv) |
| Write buffer | [scr1_write_buffer.sv](scr1/src/top/scr1_write_buffer.sv) |

Existing project documentation: [branch prediction](upgrades/02_branch_prediction/README.md), [L1 cache](upgrades/01_l1_cache/README.md), [SCR1 simulation guide](scr1/README.md).

## Development and verification

1. Establish reproducible Verilator results for this exact integrated baseline.
2. Review and correct branch prediction behavior, including compressed instructions and return handling.
3. Validate each change with unit tests and applicable processor-level regression.
4. Measure performance and synthesis cost only after functional acceptance.

Earlier standalone predictor and processor experiments used separate source snapshots. Their results are not certification of this branch. No new simulation or synthesis is claimed by this documentation update.

## Credits and licensing

Based on [Syntacore SCR1](https://github.com/syntacore/scr1) and the original [RISC_opravdan project](https://github.com/diofiveal/RISC_opravdan). Original source notices and [SCR1 licence](scr1/LICENSE) are retained.
