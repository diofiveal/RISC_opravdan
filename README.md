# SCR1-BPU

Research and development of the branch predictor for a modified Syntacore SCR1 RISC-V processor (RISC оправдан).

**Status: experimental; MAX/AHB regression: 221/224 PASS with BPU ON (TASK-BPU-021, RTL d8ea2a7). True OFF regression pending. Not a certified release.**

The IFU queue fix resolves 119 previously failing BPU ON cases relative to TASK-BPU-017. All seven directed ON tests pass. TASK-BPU-022 reports that both TASK-BPU-021 models had BPU enabled, so the OFF result is not established. Three FENCE.I failures remain in the ON regression. Initial ON-only performance and synthesis results are recorded in the Russian specification; no speedup is claimed.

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
