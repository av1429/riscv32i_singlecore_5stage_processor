Changelog
=========

All notable changes to this project will be documented in this file.

The format follows `Keep a Changelog <https://keepachangelog.com/>`_.
This repository is currently pre-simulation: **BSC compilation passes,
but no functional simulation, workload execution, synthesis, timing, or
power measurements have been performed yet.**

[Unreleased]
------------

Planned
~~~~~~~

- Bluesim and/or generated-Verilog testbench with self-checking RV32I tests,
  forwarding/hazard edge cases, trap checks, and retirement-trace checking.
- Assembled RV32I workload hex images and measured CPI/IPC/counter results.
- Memory wait-state/ready-valid handshake and synchronous-read SRAM/BRAM
  adapters.
- Expand ``workloads/memory/memory.S`` to cover byte lanes 1, 2, and 3.
- Synthesis, STA timing closure (with user-supplied SDC values), area, and
  power reports.

[0.1.0] - 2026-12-28
--------------------

Added
~~~~~

- Modular in-order, single-issue 5-stage RV32I processor in **Bluespec
  SystemVerilog (BSV)** under ``bsv/``:

  - ``bsv/common/``: ``DesignParameters``, ``RV32I_Types``, ``ALU``,
    ``BranchComparator``, ``InstructionDecoder``, ``ImmediateGenerator``,
    ``ControlUnit``, ``DecodeStage``, ``RegisterFile`` (``x1..x31`` with
    explicit combinational ``WB -> ID`` bypass), ``ForwardingMux``,
    ``LoadStoreUnit``, ``MemoryStage``, ``ExceptionUnit``,
    ``InstructionMemory``, ``DataMemory``, ``PerformanceCounters``
    (9 ``UInt#(64)`` counters and ``UInt#(2)`` refill-window countdown),
    and ``CoreMonitor``.
  - ``bsv/pipeline_5stage/``: ``PipelineRegisters``, ``ForwardingUnit``
    (``EX/MEM`` non-load > ``MEM/WB`` > captured register; matching ``MEM``
    loads block stale ``WB`` definitions), ``HazardDetectionUnit``
    (1-bubble load-use stall), ``BranchControl`` (``JALR`` bit-0 clear,
    2-cycle nominal taken penalty), and ``RV32I_5StageCore``.
  - ``bsv/top/RV32I_5StageTop.bsv``: zero-wait Harvard top wiring the core
    to 4 KiB ``IMEM`` (``0x0000_0000``) and 4 KiB ``DMEM`` (``0x0001_0000``)
    via a single unconditional rule (``rl_step``), exposing ``status()`` as
    ``always_ready``.
- Registered core request interface (``imemRequest``, ``imemAddress``,
  ``dmemRequest``) separated from ``step(imemInstruction, dmemReadWord)`` to
  prevent combinational loops through external zero-wait memories.
- Synchronous active-low reset (``RST_N``), stop-and-report exception
  handling (alignment, illegal instruction, ``ECALL``, ``EBREAK``), and
  drain-before-``halted`` behavior.
- Build and repo configuration: ``config/bsc_flags.mk``, ``Makefile``
  (``check-bsv``, ``verilog``, ``sim-build``, ``clean``), and
  ``.gitignore``.
- Documentation under ``docs/`` covering architecture, 5-stage pipeline,
  RV32I instruction support, forwarding/hazards, branch handling,
  memory/environment contract, performance/timing methodology, and
  area/power methodology.
- Five RV32I assembly workloads (``arithmetic``, ``branch``, ``memory``,
  ``mixed``, ``dependency``) with ``workloads/linker.ld``.
- Standard-library Python counter-analysis script
  (``scripts/performance_analysis.py``), empty report templates
  (``reports/``), and parameterized SDC template
  (``constraints/clock_constraints.sdc`` targeting ``CLK`` and ``RST_N``).

Verified
~~~~~~~~

- ``make clean && make check-bsv`` succeeds with ``bsc -verilog`` and
  ``bsc -sim`` producing **0 errors and 0 warnings**.
- Generated BSC schedules confirm ``mkRV32I_5StageTop`` has a single
  unblocked rule (``top_rl_step``) and ``mkRV32I_5StageCore`` read methods
  are mutually conflict-free and sequenced strictly before ``step``.
