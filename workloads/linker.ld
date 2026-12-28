ENTRY(_start)
MEMORY {
  IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 4K
  DMEM (rw) : ORIGIN = 0x00010000, LENGTH = 4K
}
SECTIONS {
  .text : ALIGN(4) { KEEP(*(.text.start)) *(.text*) } > IMEM
  .data : ALIGN(4) { *(.rodata*) *(.data*) *(.sdata*) } > DMEM
  .bss (NOLOAD) : ALIGN(4) { *(.bss*) *(.sbss*) *(COMMON) } > DMEM
  /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }
}
