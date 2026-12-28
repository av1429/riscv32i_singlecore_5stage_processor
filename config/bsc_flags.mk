# Shared Bluespec Compiler (BSC) configuration for the RV32I 5-stage processor.
BSC        ?= bsc
BSV_PATHS   = +:bsv/common:bsv/pipeline_5stage:bsv/top
BUILD_DIR  ?= build
BDIR        = $(BUILD_DIR)/bdir
VDIR        = $(BUILD_DIR)/verilog
SIMDIR      = $(BUILD_DIR)/sim
INFO_DIR    = $(BUILD_DIR)/info

TOP_FILE    = bsv/top/RV32I_5StageTop.bsv
TOP_MODULE  = mkRV32I_5StageTop

BSC_COMMON_FLAGS = -u -p $(BSV_PATHS) -bdir $(BDIR) -info-dir $(INFO_DIR) -show-schedule -aggressive-conditions
BSC_VERILOG_FLAGS = $(BSC_COMMON_FLAGS) -verilog -vdir $(VDIR) -g $(TOP_MODULE)
BSC_SIM_FLAGS     = $(BSC_COMMON_FLAGS) -sim -simdir $(SIMDIR) -g $(TOP_MODULE)
