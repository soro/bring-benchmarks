	.intel_syntax noprefix
	.file	"spsc_payload_codegen.cpp"
	.text
	.globl	spsc_payload_write              # -- Begin function spsc_payload_write
	.p2align	4
	.type	spsc_payload_write,@function
spsc_payload_write:                     # @spsc_payload_write
	.cfi_startproc
# %bb.0:
	test	rdx, rdx
	je	.LBB0_8
# %bb.1:
	push	r15
	.cfi_def_cfa_offset 16
	push	r14
	.cfi_def_cfa_offset 24
	push	rbx
	.cfi_def_cfa_offset 32
	.cfi_offset rbx, -32
	.cfi_offset r14, -24
	.cfi_offset r15, -16
	add	rdx, rsi
	jmp	.LBB0_2
	.p2align	4
.LBB0_6:                                #   in Loop: Header=BB0_2 Depth=1
	mov	rsi, rcx
	cmp	rcx, rdx
	je	.LBB0_7
.LBB0_2:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB0_3 Depth 2
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 24]
	je	.LBB0_3
.LBB0_4:                                #   in Loop: Header=BB0_2 Depth=1
	lea	rcx, [rsi + 1]
	lea	r9, [rsi + 2]
	lea	r10, [rsi + 3]
	lea	r11, [rsi + 4]
	lea	rbx, [rsi + 5]
	lea	r14, [rsi + 6]
	mov	r8, qword ptr [rdi]
	mov	r15d, eax
	shl	r15d, 6
	and	r15d, 1048512
	mov	qword ptr [r8 + r15 + 192], rsi
	add	rsi, 7
	mov	qword ptr [r8 + r15 + 200], rcx
	mov	qword ptr [r8 + r15 + 208], r9
	mov	qword ptr [r8 + r15 + 216], r10
	mov	qword ptr [r8 + r15 + 224], r11
	mov	qword ptr [r8 + r15 + 232], rbx
	mov	qword ptr [r8 + r15 + 240], r14
	mov	qword ptr [r8 + r15 + 248], rsi
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	qword ptr [r8], rax
	test	al, 3
	jne	.LBB0_6
# %bb.5:                                #   in Loop: Header=BB0_2 Depth=1
	mov	qword ptr [r8 + 64], rax
	jmp	.LBB0_6
.LBB0_3:                                #   Parent Loop BB0_2 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	mov	rax, qword ptr [rdi]
	mov	rcx, qword ptr [rax + 128]
	add	rcx, 16384
	mov	qword ptr [rdi + 24], rcx
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, rcx
	jne	.LBB0_4
	jmp	.LBB0_3
.LBB0_7:
	pop	rbx
	.cfi_def_cfa_offset 24
	pop	r14
	.cfi_def_cfa_offset 16
	pop	r15
	.cfi_def_cfa_offset 8
	.cfi_restore rbx
	.cfi_restore r14
	.cfi_restore r15
.LBB0_8:
	ret
.Lfunc_end0:
	.size	spsc_payload_write, .Lfunc_end0-spsc_payload_write
	.cfi_endproc
                                        # -- End function
	.ident	"clang version 22.1.8 (Fedora 22.1.8-4.fc44)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __gxx_personality_v0
