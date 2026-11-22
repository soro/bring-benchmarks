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
	je	.LBB0_7
# %bb.1:
	add	rdx, rsi
	jmp	.LBB0_2
	.p2align	4
.LBB0_6:                                #   in Loop: Header=BB0_2 Depth=1
	mov	rsi, r8
	cmp	r8, rdx
	je	.LBB0_7
.LBB0_2:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB0_3 Depth 2
	mov	rax, qword ptr [rdi + 16]
	cmp	rax, qword ptr [rdi + 24]
	je	.LBB0_3
.LBB0_4:                                #   in Loop: Header=BB0_2 Depth=1
	mov	rcx, qword ptr [rdi]
	mov	r9d, eax
	shl	r9d, 6
	and	r9d, 1048512
	mov	qword ptr [rcx + r9 + 192], rsi
	lea	r8, [rsi + 1]
	mov	qword ptr [rcx + r9 + 200], r8
	lea	r10, [rsi + 2]
	mov	qword ptr [rcx + r9 + 208], r10
	lea	r10, [rsi + 3]
	mov	qword ptr [rcx + r9 + 216], r10
	lea	r10, [rsi + 4]
	mov	qword ptr [rcx + r9 + 224], r10
	lea	r10, [rsi + 5]
	mov	qword ptr [rcx + r9 + 232], r10
	lea	r10, [rsi + 6]
	mov	qword ptr [rcx + r9 + 240], r10
	add	rsi, 7
	mov	qword ptr [rcx + r9 + 248], rsi
	inc	rax
	mov	qword ptr [rdi + 16], rax
	mov	qword ptr [rcx], rax
	test	al, 3
	jne	.LBB0_6
# %bb.5:                                #   in Loop: Header=BB0_2 Depth=1
	mov	qword ptr [rcx + 64], rax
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
	ret
.Lfunc_end0:
	.size	spsc_payload_write, .Lfunc_end0-spsc_payload_write
	.cfi_endproc
                                        # -- End function
	.ident	"clang version 22.1.8 (Fedora 22.1.8-4.fc44)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __gxx_personality_v0
