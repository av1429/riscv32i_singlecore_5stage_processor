include config/bsc_flags.mk

CORE_WORKLOADS := arithmetic branch memory mixed dependency
EDGE_TESTS     := edge_cases \
                  trap_misaligned_lh \
                  trap_misaligned_lw \
                  trap_misaligned_sh \
                  trap_misaligned_sw \
                  trap_misaligned_jalr \
                  trap_illegal \
                  trap_ebreak \
                  trap_ecall_drain

ALL_PROGRAMS := $(CORE_WORKLOADS) $(EDGE_TESTS)

.PHONY: all check-bsv verilog sim-build workloads sim-run clean help

all: check-bsv

help:
	@echo "Targets:"
	@echo "  check-bsv  - Compile RV32I_5StageTop.bsv with bsc -verilog and link Bluesim TB"
	@echo "  verilog    - Generate Verilog for $(TOP_MODULE) under $(VDIR)/"
	@echo "  sim-build  - Compile and link Bluesim testbench $(SIM_BIN)"
	@echo "  workloads  - Assemble RV32I workloads & edge tests into $(WKDIR)/*.hex"
	@echo "  sim-run    - Build workloads + Bluesim TB, verify all tests, run performance_analysis.py"
	@echo "  clean      - Remove $(BUILD_DIR)/ and generated artifacts"

$(BDIR) $(VDIR) $(SIMDIR) $(INFO_DIR) $(WKDIR):
	mkdir -p $@

check-bsv: verilog sim-build
	@echo "BSC compile check complete for $(TOP_MODULE) and $(TB_MODULE)."

verilog: | $(BDIR) $(VDIR) $(INFO_DIR)
	@command -v $(BSC) >/dev/null 2>&1 || { echo "Error: $(BSC) not found on PATH."; exit 1; }
	$(BSC) $(BSC_VERILOG_FLAGS) $(TOP_FILE)

sim-build: | $(BDIR) $(SIMDIR) $(INFO_DIR)
	@command -v $(BSC) >/dev/null 2>&1 || { echo "Error: $(BSC) not found on PATH."; exit 1; }
	$(BSC) $(BSC_SIM_FLAGS) $(TB_FILE)
	$(BSC) -sim -bdir $(BDIR) -simdir $(SIMDIR) -info-dir $(INFO_DIR) -e $(TB_MODULE) -o $(SIM_BIN)

define BUILD_PROGRAM
$(WKDIR)/$(1)/imem.hex $(WKDIR)/$(1)/dmem.hex: $(2) workloads/linker.ld scripts/bin_to_hex.py | $(WKDIR)
	@mkdir -p $(WKDIR)/$(1)
	$(RISCV_CC) $(RISCV_CFLAGS) $(2) -o $(WKDIR)/$(1)/program.elf
	$(RISCV_OBJCOPY) -O binary --only-section=.text $(WKDIR)/$(1)/program.elf $(WKDIR)/$(1)/imem.bin
	$(RISCV_OBJCOPY) -O binary --only-section=.data $(WKDIR)/$(1)/program.elf $(WKDIR)/$(1)/dmem.bin
	python3 scripts/bin_to_hex.py --input $(WKDIR)/$(1)/imem.bin --output $(WKDIR)/$(1)/imem.hex --words $(MEM_WORDS)
	python3 scripts/bin_to_hex.py --input $(WKDIR)/$(1)/dmem.bin --output $(WKDIR)/$(1)/dmem.hex --words $(MEM_WORDS)
endef

$(foreach w,$(CORE_WORKLOADS),$(eval $(call BUILD_PROGRAM,$(w),workloads/$(w)/$(w).S)))
$(foreach t,$(EDGE_TESTS),$(eval $(call BUILD_PROGRAM,$(t),workloads/edge_cases/$(t).S)))

workloads: $(foreach p,$(ALL_PROGRAMS),$(WKDIR)/$(p)/imem.hex $(WKDIR)/$(p)/dmem.hex)
	@echo "Built word-indexed hex images for $(words $(ALL_PROGRAMS)) programs under $(WKDIR)/."

sim-run: workloads sim-build
	python3 scripts/run_verification.py --sim-bin $(SIM_BIN) --workloads-dir $(WKDIR) --csv-out $(SIMDIR)/measurements.csv
	@rm -f $(SIMDIR)/performance.json
	python3 scripts/performance_analysis.py --input $(SIMDIR)/measurements.csv --output $(SIMDIR)/performance.json
	@echo "Performance summary written to $(SIMDIR)/performance.json."

clean:
	rm -rf $(BUILD_DIR)
	find bsv -type f \( -name '*.bo' -o -name '*.ba' -o -name '*.v' -o -name '*.vcd' -o -name '*.fst' -o -name '*.cxx' -o -name '*.h' -o -name '*.o' \) -delete
