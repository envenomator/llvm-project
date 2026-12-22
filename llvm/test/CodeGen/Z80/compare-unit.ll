; RUN: llc -mtriple=ez80-none-elf -z80-gas-style < %s | FileCheck %s
declare void @sink()

define void @one(i24 %x) minsize optsize {
; CHECK-LABEL: _one:
; CHECK: dec hl
; CHECK-NEXT: add hl, bc
; CHECK-NEXT: or a, a
; CHECK-NEXT: sbc hl, bc
; CHECK-NEXT: call z, _sink
  %c = icmp eq i24 %x, 1
  br i1 %c, label %yes, label %end
yes:
  call void @sink()
  br label %end
end:
  ret void
}

define void @minus(i24 %x) minsize optsize {
; CHECK-LABEL: _minus:
; CHECK: inc hl
; CHECK-NEXT: add hl, bc
; CHECK-NEXT: or a, a
; CHECK-NEXT: sbc hl, bc
; CHECK-NEXT: call nz, _sink
  %c = icmp ne i24 %x, -1
  br i1 %c, label %yes, label %end
yes:
  call void @sink()
  br label %end
end:
  ret void
}
