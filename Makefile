include config/bsc_flags.mk

.PHONY: all check-bsv verilog sim-build clean help

all: check-bsv

help:
	@echo "Targets:"
	@echo "  check-bsv  - Compile RV32I_5StageTop.bsv with bsc -verilog (and bsc -sim)"
	@echo "  verilog    - Generate Verilog for $(TOP_MODULE) under $(VDIR)/"
	@echo "  sim-build  - Compile $(TOP_MODULE) for Bluesim under $(SIMDIR)/"
	@echo "  clean      - Remove $(BUILD_DIR)/ and generated BSC/simulation artifacts"

$(BDIR) $(VDIR) $(SIMDIR) $(INFO_DIR):
	mkdir -p $@

check-bsv: verilog sim-build
	@echo "BSC compile check complete for $(TOP_MODULE)."

verilog: | $(BDIR) $(VDIR) $(INFO_DIR)
	@command -v $(BSC) >/dev/null 2>&1 || { echo "Error: $(BSC) not found on PATH."; exit 1; }
	$(BSC) $(BSC_VERILOG_FLAGS) $(TOP_FILE)

sim-build: | $(BDIR) $(SIMDIR) $(INFO_DIR)
	@command -v $(BSC) >/dev/null 2>&1 || { echo "Error: $(BSC) not found on PATH."; exit 1; }
	$(BSC) $(BSC_SIM_FLAGS) $(TOP_FILE)

clean:
	rm -rf $(BUILD_DIR)
	find bsv -type f \( -name '*.bo' -o -name '*.ba' -o -name '*.v' -o -name '*.vcd' -o -name '*.fst' -o -name '*.cxx' -o -name '*.h' -o -name '*.o' \) -delete
