; RUN: llc -mtriple=ez80-none-elf -z80-gas-style -verify-machineinstrs < %s | FileCheck %s
; Keep the small object addressable from IX across a call even if a large
; array appears first. Do not preallocate the array ahead of spill slots.
; CHECK-LABEL: _near_slot:
; CHECK: ld (ix - [[OFFSET:[0-9]+]]), hl
; CHECK: call _fill
; CHECK: ld hl, (ix - [[OFFSET]])
; CHECK: ret
declare void @fill(ptr)
define i24 @near_slot(i24 %value) minsize optsize {
entry:
  %buf = alloca [770 x i8], align 1
  %small = alloca i24, align 1
  store volatile i24 %value, ptr %small, align 1
  call void @fill(ptr %buf)
  %v = load volatile i24, ptr %small, align 1
  ret i24 %v
}
