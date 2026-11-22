	.intel_syntax noprefix
	.file	"spsc_codegen.cpp"
	.text
	.globl	spsc_write                      # -- Begin function spsc_write
	.p2align	4
	.type	spsc_write,@function
spsc_write:                             # @spsc_write
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 24]
	je	.LBB0_1
.LBB0_3:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	movups	xmm0, xmmword ptr [rsi]
	movups	xmm1, xmmword ptr [rsi + 16]
	movups	xmm2, xmmword ptr [rsi + 32]
	movups	xmm3, xmmword ptr [rsi + 48]
	movups	xmmword ptr [rcx + rdx + 624], xmm3
	movups	xmmword ptr [rcx + rdx + 608], xmm2
	movups	xmmword ptr [rcx + rdx + 592], xmm1
	movups	xmmword ptr [rcx + rdx + 576], xmm0
	mov	rdx, rax
	inc	rdx
	mov	qword ptr [rdi + 16], rdx
	and	eax, 28
	shl	eax, 4
	mov	qword ptr [rcx + rax], rdx
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB0_1:
	mov	rax, qword ptr [rdi]
	mov	rcx, qword ptr [rax + 512]
	add	rcx, 16384
	mov	qword ptr [rdi + 24], rcx
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, rcx
	jne	.LBB0_3
# %bb.2:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end0:
	.size	spsc_write, .Lfunc_end0-spsc_write
	.cfi_endproc
                                        # -- End function
	.globl	spsc_read                       # -- Begin function spsc_read
	.p2align	4
	.type	spsc_read,@function
spsc_read:                              # @spsc_read
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 32]
	je	.LBB1_1
.LBB1_8:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	mov	r8, qword ptr [rcx + rdx + 576]
	add	r8, qword ptr [rsi]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 584]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 592]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 600]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 608]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 616]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 624]
	mov	qword ptr [rsi], r8
	add	r8, qword ptr [rcx + rdx + 632]
	mov	qword ptr [rsi], r8
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB1_1:
	mov	rcx, qword ptr [rdi + 40]
	cmp	rax, rcx
	jne	.LBB1_3
# %bb.2:
	mov	rcx, qword ptr [rdi]
	mov	qword ptr [rcx + 512], rax
	mov	ecx, 4096
	add	rcx, qword ptr [rdi + 40]
	mov	qword ptr [rdi + 40], rcx
	mov	rax, qword ptr [rdi + 16]
.LBB1_3:
	mov	rdx, qword ptr [rdi + 24]
	cmp	rax, rdx
	jne	.LBB1_7
# %bb.4:
	mov	rcx, qword ptr [rdi]
	and	eax, 28
	shl	eax, 4
	mov	rdx, qword ptr [rcx + rax]
	mov	rax, qword ptr [rdi + 16]
	mov	rcx, rax
	sub	rcx, rdx
	cmp	rcx, -16384
	jb	.LBB1_5
# %bb.6:
	mov	qword ptr [rdi + 24], rdx
	mov	rcx, qword ptr [rdi + 40]
.LBB1_7:
	sub	rdx, rax
	sub	rcx, rax
	cmp	rcx, rdx
	cmovae	rcx, rdx
	add	rcx, rax
	mov	qword ptr [rdi + 32], rcx
	jmp	.LBB1_8
.LBB1_5:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end1:
	.size	spsc_read, .Lfunc_end1-spsc_read
	.cfi_endproc
                                        # -- End function
	.globl	banked_write                    # -- Begin function banked_write
	.p2align	4
	.type	banked_write,@function
banked_write:                           # @banked_write
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 24]
	je	.LBB2_1
.LBB2_3:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	movups	xmm0, xmmword ptr [rsi]
	movups	xmm1, xmmword ptr [rsi + 16]
	movups	xmm2, xmmword ptr [rsi + 32]
	movups	xmm3, xmmword ptr [rsi + 48]
	movups	xmmword ptr [rcx + rdx + 624], xmm3
	movups	xmmword ptr [rcx + rdx + 608], xmm2
	movups	xmmword ptr [rcx + rdx + 592], xmm1
	movups	xmmword ptr [rcx + rdx + 576], xmm0
	mov	rdx, rax
	inc	rdx
	mov	qword ptr [rdi + 16], rdx
	and	eax, 28
	shl	eax, 4
	mov	qword ptr [rcx + rax], rdx
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB2_1:
	mov	rax, qword ptr [rdi]
	mov	rcx, qword ptr [rax + 512]
	add	rcx, 16384
	mov	qword ptr [rdi + 24], rcx
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, rcx
	jne	.LBB2_3
# %bb.2:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end2:
	.size	banked_write, .Lfunc_end2-banked_write
	.cfi_endproc
                                        # -- End function
	.globl	banked_read                     # -- Begin function banked_read
	.p2align	4
	.type	banked_read,@function
banked_read:                            # @banked_read
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 32]
	je	.LBB3_1
.LBB3_8:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	mov	rcx, qword ptr [rcx + rdx + 576]
	add	qword ptr [rsi], rcx
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB3_1:
	mov	rcx, qword ptr [rdi + 40]
	cmp	rax, rcx
	jne	.LBB3_3
# %bb.2:
	mov	rcx, qword ptr [rdi]
	mov	qword ptr [rcx + 512], rax
	mov	ecx, 4096
	add	rcx, qword ptr [rdi + 40]
	mov	qword ptr [rdi + 40], rcx
	mov	rax, qword ptr [rdi + 16]
.LBB3_3:
	mov	rdx, qword ptr [rdi + 24]
	cmp	rax, rdx
	jne	.LBB3_7
# %bb.4:
	mov	rcx, qword ptr [rdi]
	and	eax, 28
	shl	eax, 4
	mov	rdx, qword ptr [rcx + rax]
	mov	rax, qword ptr [rdi + 16]
	mov	rcx, rax
	sub	rcx, rdx
	cmp	rcx, -16384
	jb	.LBB3_5
# %bb.6:
	mov	qword ptr [rdi + 24], rdx
	mov	rcx, qword ptr [rdi + 40]
.LBB3_7:
	sub	rdx, rax
	sub	rcx, rax
	cmp	rcx, rdx
	cmovae	rcx, rdx
	add	rcx, rax
	mov	qword ptr [rdi + 32], rcx
	jmp	.LBB3_8
.LBB3_5:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end3:
	.size	banked_read, .Lfunc_end3-banked_read
	.cfi_endproc
                                        # -- End function
	.globl	banked_write_batch              # -- Begin function banked_write_batch
	.p2align	4
	.type	banked_write_batch,@function
banked_write_batch:                     # @banked_write_batch
	.cfi_startproc
# %bb.0:
	push	r15
	.cfi_def_cfa_offset 16
	push	r14
	.cfi_def_cfa_offset 24
	push	r12
	.cfi_def_cfa_offset 32
	push	rbx
	.cfi_def_cfa_offset 40
	push	rax
	.cfi_def_cfa_offset 48
	.cfi_offset rbx, -40
	.cfi_offset r12, -32
	.cfi_offset r14, -24
	.cfi_offset r15, -16
	test	rdx, rdx
	je	.LBB4_7
# %bb.1:
	mov	r14, qword ptr [rdi + 16]
	mov	rax, qword ptr [rdi + 24]
	cmp	r14, rax
	je	.LBB4_14
.LBB4_2:
	mov	rcx, rax
	sub	rcx, r14
	mov	r8d, r14d
	and	r8d, 16383
	mov	ebx, 16384
	sub	rbx, r8
	cmp	rcx, rdx
	cmovae	rcx, rdx
	cmp	rbx, rcx
	jb	.LBB4_5
# %bb.3:
	mov	rbx, rcx
	cmp	rax, r14
	jne	.LBB4_5
.LBB4_7:
	xor	ebx, ebx
	jmp	.LBB4_13
.LBB4_5:
	mov	r15, qword ptr [rdi]
	mov	eax, r14d
	shl	eax, 6
	and	eax, 1048512
	add	rax, r15
	add	rax, 576
	mov	rdx, rbx
	shl	rdx, 6
	mov	r12, rdi
	mov	rdi, rax
	call	memcpy@PLT
	lea	rax, [rbx + r14]
	mov	qword ptr [r12 + 16], rax
	mov	ecx, r14d
	and	ecx, 3
	add	rcx, rbx
	add	rcx, 3
	shr	rcx, 2
	cmp	rcx, 8
	mov	esi, 8
	cmovb	rsi, rcx
	shr	r14, 2
	lea	rdx, [rsi - 1]
	mov	ecx, esi
	and	ecx, 3
	cmp	rdx, 3
	jae	.LBB4_8
# %bb.6:
	xor	edx, edx
	jmp	.LBB4_11
.LBB4_8:
	and	esi, 12
	xor	edx, edx
	mov	rdi, r14
	.p2align	4
.LBB4_9:                                # =>This Inner Loop Header: Depth=1
	mov	r8d, edi
	and	r8d, 7
	shl	r8d, 6
	mov	qword ptr [r15 + r8], rax
	lea	r8d, [rdi + 1]
	and	r8d, 7
	shl	r8d, 6
	mov	qword ptr [r15 + r8], rax
	lea	r8d, [rdi + 2]
	and	r8d, 7
	shl	r8d, 6
	mov	qword ptr [r15 + r8], rax
	lea	r8d, [rdi + 3]
	and	r8d, 7
	shl	r8d, 6
	mov	qword ptr [r15 + r8], rax
	add	rdx, 4
	add	rdi, 4
	cmp	rsi, rdx
	jne	.LBB4_9
# %bb.10:
	test	rcx, rcx
	je	.LBB4_13
.LBB4_11:
	add	rdx, r14
	.p2align	4
.LBB4_12:                               # =>This Inner Loop Header: Depth=1
	mov	esi, edx
	and	esi, 7
	shl	esi, 6
	mov	qword ptr [r15 + rsi], rax
	inc	rdx
	dec	rcx
	jne	.LBB4_12
.LBB4_13:
	mov	rax, rbx
	add	rsp, 8
	.cfi_def_cfa_offset 40
	pop	rbx
	.cfi_def_cfa_offset 32
	pop	r12
	.cfi_def_cfa_offset 24
	pop	r14
	.cfi_def_cfa_offset 16
	pop	r15
	.cfi_def_cfa_offset 8
	ret
.LBB4_14:
	.cfi_def_cfa_offset 48
	mov	rax, qword ptr [rdi]
	mov	rax, qword ptr [rax + 512]
	add	rax, 16384
	mov	qword ptr [rdi + 24], rax
	mov	r14, qword ptr [rdi + 16]
	cmp	r14, rax
	jne	.LBB4_2
	jmp	.LBB4_7
.Lfunc_end4:
	.size	banked_write_batch, .Lfunc_end4-banked_write_batch
	.cfi_endproc
                                        # -- End function
	.globl	dual_write                      # -- Begin function dual_write
	.p2align	4
	.type	dual_write,@function
dual_write:                             # @dual_write
	.cfi_startproc
# %bb.0:
	mov	rcx, qword ptr [rdi + 16]
	cmp	rcx, qword ptr [rdi + 24]
	je	.LBB5_1
.LBB5_3:
	mov	rdx, qword ptr [rdi]
	mov	eax, ecx
	shl	eax, 6
	and	eax, 1048512
	movups	xmm0, xmmword ptr [rsi]
	movups	xmm1, xmmword ptr [rsi + 16]
	movups	xmm2, xmmword ptr [rsi + 32]
	movups	xmm3, xmmword ptr [rsi + 48]
	movups	xmmword ptr [rdx + rax + 240], xmm3
	movups	xmmword ptr [rdx + rax + 224], xmm2
	movups	xmmword ptr [rdx + rax + 208], xmm1
	movups	xmmword ptr [rdx + rax + 192], xmm0
	inc	rcx
	mov	qword ptr [rdi + 16], rcx
	mov	qword ptr [rdx], rcx
	mov	al, 1
	test	cl, 3
	je	.LBB5_4
# %bb.5:
                                        # kill: def $al killed $al killed $eax
	ret
.LBB5_4:
	mov	qword ptr [rdx + 64], rcx
                                        # kill: def $al killed $al killed $eax
	ret
.LBB5_1:
	mov	rax, qword ptr [rdi]
	mov	rax, qword ptr [rax + 128]
	add	rax, 16384
	mov	qword ptr [rdi + 24], rax
	mov	rcx, qword ptr [rdi + 16]
	cmp	rcx, rax
	jne	.LBB5_3
# %bb.2:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end5:
	.size	dual_write, .Lfunc_end5-dual_write
	.cfi_endproc
                                        # -- End function
	.globl	dual_read                       # -- Begin function dual_read
	.p2align	4
	.type	dual_read,@function
dual_read:                              # @dual_read
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 32]
	je	.LBB6_1
.LBB6_10:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	mov	rcx, qword ptr [rcx + rdx + 192]
	add	qword ptr [rsi], rcx
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB6_1:
	mov	rcx, qword ptr [rdi + 40]
	cmp	rax, rcx
	jne	.LBB6_3
# %bb.2:
	mov	rcx, qword ptr [rdi]
	mov	qword ptr [rcx + 128], rax
	mov	ecx, 4096
	add	rcx, qword ptr [rdi + 40]
	mov	qword ptr [rdi + 40], rcx
	mov	rax, qword ptr [rdi + 16]
.LBB6_3:
	mov	rdx, qword ptr [rdi + 24]
	cmp	rax, rdx
	jne	.LBB6_9
# %bb.4:
	mov	rcx, qword ptr [rdi]
	mov	rdx, qword ptr [rcx + 64]
	sub	rax, rdx
	cmp	rax, -16385
	ja	.LBB6_6
# %bb.5:
	mov	rdx, qword ptr [rcx]
.LBB6_6:
	mov	rax, qword ptr [rdi + 16]
	mov	rcx, rax
	sub	rcx, rdx
	cmp	rcx, -16384
	jb	.LBB6_7
# %bb.8:
	mov	qword ptr [rdi + 24], rdx
	mov	rcx, qword ptr [rdi + 40]
.LBB6_9:
	sub	rdx, rax
	sub	rcx, rax
	cmp	rcx, rdx
	cmovae	rcx, rdx
	add	rcx, rax
	mov	qword ptr [rdi + 32], rcx
	jmp	.LBB6_10
.LBB6_7:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end6:
	.size	dual_read, .Lfunc_end6-dual_read
	.cfi_endproc
                                        # -- End function
	.globl	dual_write_batch                # -- Begin function dual_write_batch
	.p2align	4
	.type	dual_write_batch,@function
dual_write_batch:                       # @dual_write_batch
	.cfi_startproc
# %bb.0:
	push	r15
	.cfi_def_cfa_offset 16
	push	r14
	.cfi_def_cfa_offset 24
	push	r12
	.cfi_def_cfa_offset 32
	push	rbx
	.cfi_def_cfa_offset 40
	push	rax
	.cfi_def_cfa_offset 48
	.cfi_offset rbx, -40
	.cfi_offset r12, -32
	.cfi_offset r14, -24
	.cfi_offset r15, -16
	test	rdx, rdx
	je	.LBB7_7
# %bb.1:
	mov	r14, qword ptr [rdi + 16]
	mov	rax, qword ptr [rdi + 24]
	cmp	r14, rax
	je	.LBB7_9
.LBB7_2:
	mov	rcx, rax
	sub	rcx, r14
	mov	r8d, r14d
	and	r8d, 16383
	mov	ebx, 16384
	sub	rbx, r8
	cmp	rcx, rdx
	cmovae	rcx, rdx
	cmp	rbx, rcx
	jb	.LBB7_5
# %bb.3:
	mov	rbx, rcx
	cmp	rax, r14
	jne	.LBB7_5
.LBB7_7:
	xor	ebx, ebx
	jmp	.LBB7_8
.LBB7_5:
	mov	r15, qword ptr [rdi]
	mov	eax, r14d
	shl	eax, 6
	and	eax, 1048512
	add	rax, r15
	add	rax, 192
	mov	rdx, rbx
	shl	rdx, 6
	mov	r12, rdi
	mov	rdi, rax
	call	memcpy@PLT
	add	r14, rbx
	mov	qword ptr [r12 + 16], r14
	mov	qword ptr [r15], r14
	mov	eax, r14d
	and	eax, 3
	cmp	rax, rbx
	jae	.LBB7_8
# %bb.6:
	and	r14, -4
	mov	qword ptr [r15 + 64], r14
.LBB7_8:
	mov	rax, rbx
	add	rsp, 8
	.cfi_def_cfa_offset 40
	pop	rbx
	.cfi_def_cfa_offset 32
	pop	r12
	.cfi_def_cfa_offset 24
	pop	r14
	.cfi_def_cfa_offset 16
	pop	r15
	.cfi_def_cfa_offset 8
	ret
.LBB7_9:
	.cfi_def_cfa_offset 48
	mov	rax, qword ptr [rdi]
	mov	rax, qword ptr [rax + 128]
	add	rax, 16384
	mov	qword ptr [rdi + 24], rax
	mov	r14, qword ptr [rdi + 16]
	cmp	r14, rax
	jne	.LBB7_2
	jmp	.LBB7_7
.Lfunc_end7:
	.size	dual_write_batch, .Lfunc_end7-dual_write_batch
	.cfi_endproc
                                        # -- End function
	.globl	single_write                    # -- Begin function single_write
	.p2align	4
	.type	single_write,@function
single_write:                           # @single_write
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 24]
	je	.LBB8_1
.LBB8_3:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	movups	xmm0, xmmword ptr [rsi]
	movups	xmm1, xmmword ptr [rsi + 16]
	movups	xmm2, xmmword ptr [rsi + 32]
	movups	xmm3, xmmword ptr [rsi + 48]
	movups	xmmword ptr [rcx + rdx + 176], xmm3
	movups	xmmword ptr [rcx + rdx + 160], xmm2
	movups	xmmword ptr [rcx + rdx + 144], xmm1
	movups	xmmword ptr [rcx + rdx + 128], xmm0
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	qword ptr [rcx], rax
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB8_1:
	mov	rax, qword ptr [rdi]
	mov	rcx, qword ptr [rax + 64]
	add	rcx, 16384
	mov	qword ptr [rdi + 24], rcx
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, rcx
	jne	.LBB8_3
# %bb.2:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end8:
	.size	single_write, .Lfunc_end8-single_write
	.cfi_endproc
                                        # -- End function
	.globl	single_read                     # -- Begin function single_read
	.p2align	4
	.type	single_read,@function
single_read:                            # @single_read
	.cfi_startproc
# %bb.0:
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 32]
	je	.LBB9_1
.LBB9_8:
	mov	rcx, qword ptr [rdi]
	mov	edx, eax
	shl	edx, 6
	and	edx, 1048512
	mov	rcx, qword ptr [rcx + rdx + 128]
	add	qword ptr [rsi], rcx
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	al, 1
                                        # kill: def $al killed $al killed $eax
	ret
.LBB9_1:
	mov	rcx, qword ptr [rdi + 40]
	cmp	rax, rcx
	jne	.LBB9_3
# %bb.2:
	mov	rcx, qword ptr [rdi]
	mov	qword ptr [rcx + 64], rax
	mov	ecx, 4096
	add	rcx, qword ptr [rdi + 40]
	mov	qword ptr [rdi + 40], rcx
	mov	rax, qword ptr [rdi + 16]
.LBB9_3:
	mov	rdx, qword ptr [rdi + 24]
	cmp	rax, rdx
	jne	.LBB9_7
# %bb.4:
	mov	rax, qword ptr [rdi]
	mov	rdx, qword ptr [rax]
	mov	rax, qword ptr [rdi + 16]
	mov	rcx, rax
	sub	rcx, rdx
	cmp	rcx, -16384
	jb	.LBB9_5
# %bb.6:
	mov	qword ptr [rdi + 24], rdx
	mov	rcx, qword ptr [rdi + 40]
.LBB9_7:
	sub	rdx, rax
	sub	rcx, rax
	cmp	rcx, rdx
	cmovae	rcx, rdx
	add	rcx, rax
	mov	qword ptr [rdi + 32], rcx
	jmp	.LBB9_8
.LBB9_5:
	xor	eax, eax
                                        # kill: def $al killed $al killed $eax
	ret
.Lfunc_end9:
	.size	single_read, .Lfunc_end9-single_read
	.cfi_endproc
                                        # -- End function
	.globl	single_write_batch              # -- Begin function single_write_batch
	.p2align	4
	.type	single_write_batch,@function
single_write_batch:                     # @single_write_batch
	.cfi_startproc
# %bb.0:
	push	r15
	.cfi_def_cfa_offset 16
	push	r14
	.cfi_def_cfa_offset 24
	push	r12
	.cfi_def_cfa_offset 32
	push	rbx
	.cfi_def_cfa_offset 40
	push	rax
	.cfi_def_cfa_offset 48
	.cfi_offset rbx, -40
	.cfi_offset r12, -32
	.cfi_offset r14, -24
	.cfi_offset r15, -16
	test	rdx, rdx
	je	.LBB10_6
# %bb.1:
	mov	r14, qword ptr [rdi + 16]
	mov	rax, qword ptr [rdi + 24]
	cmp	r14, rax
	je	.LBB10_8
.LBB10_2:
	mov	rcx, rax
	sub	rcx, r14
	mov	r8d, r14d
	and	r8d, 16383
	mov	ebx, 16384
	sub	rbx, r8
	cmp	rcx, rdx
	cmovae	rcx, rdx
	cmp	rbx, rcx
	jb	.LBB10_5
# %bb.3:
	mov	rbx, rcx
	cmp	rax, r14
	jne	.LBB10_5
.LBB10_6:
	xor	ebx, ebx
	jmp	.LBB10_7
.LBB10_5:
	mov	r15, qword ptr [rdi]
	mov	eax, r14d
	shl	eax, 6
	and	eax, 1048512
	add	rax, r15
	add	rax, 128
	mov	rdx, rbx
	shl	rdx, 6
	mov	r12, rdi
	mov	rdi, rax
	call	memcpy@PLT
	add	r14, rbx
	mov	qword ptr [r12 + 16], r14
	mov	qword ptr [r15], r14
.LBB10_7:
	mov	rax, rbx
	add	rsp, 8
	.cfi_def_cfa_offset 40
	pop	rbx
	.cfi_def_cfa_offset 32
	pop	r12
	.cfi_def_cfa_offset 24
	pop	r14
	.cfi_def_cfa_offset 16
	pop	r15
	.cfi_def_cfa_offset 8
	ret
.LBB10_8:
	.cfi_def_cfa_offset 48
	mov	rax, qword ptr [rdi]
	mov	rax, qword ptr [rax + 64]
	add	rax, 16384
	mov	qword ptr [rdi + 24], rax
	mov	r14, qword ptr [rdi + 16]
	cmp	r14, rax
	jne	.LBB10_2
	jmp	.LBB10_6
.Lfunc_end10:
	.size	single_write_batch, .Lfunc_end10-single_write_batch
	.cfi_endproc
                                        # -- End function
	.ident	"clang version 22.1.8 (Fedora 22.1.8-4.fc44)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __gxx_personality_v0
