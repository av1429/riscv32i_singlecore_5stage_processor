# Shared Bluespec Compiler (BSC) and RISC-V toolchain configuration
# for the RV32I 5-stage processor.
BSC        ?= bsc
BSV_PATHS   = +:bsv/common:bsv/pipeline_5stage:bsv/top:bsv/tb
BUILD_DIR  ?= build
BDIR        = $(BUILD_DIR)/bdir
VDIR        = $(BUILD_DIR)/verilog
SIMDIR      = $(BUILD_DIR)/sim
INFO_DIR    = $(BUILD_DIR)/info
WKDIR       = $(BUILD_DIR)/workloads

TOP_FILE    = bsv/top/RV32I_5StageTop.bsv
TOP_MODULE  = mkRV32I_5StageTop

TB_FILE     = bsv/tb/Tb_RV32I_5Stage.bsv
TB_MODULE   = mkTb_RV32I_5Stage
SIM_BIN     = $(SIMDIR)/rv32i_tb

RISCV_PREFIX ?= /tools/riscv/xpack-riscv-none-elf-gcc-15.2.0-1/bin/riscv-none-elf-
RISCV_CC      = $(RISCV_PREFIX)gcc
RISCV_OBJCOPY = $(RISCV_PREFIX)objcopy
RISCV_CFLAGS  = -march=rv32i -mabi=ilp32 -nostdlib -T workloads/linker.ld
MEM_WORDS    ?= 1024

BSC_COMMON_FLAGS  = -u -p $(BSV_PATHS) -bdir $(BDIR) -info-dir $(INFO_DIR) -show-schedule -aggressive-conditions
BSC_VERILOG_FLAGS = $(BSC_COMMON_FLAGS) -verilog -vdir $(VDIR) -g $(TOP_MODULE)
BSC_SIM_FLAGS     = $(BSC_COMMON_FLAGS) -sim -simdir $(SIMDIR) -g $(TB_MODULE)
