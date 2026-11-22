_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE
.Lfunc_begin28:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception28
# %bb.0:
	pushq	%rbp
	.cfi_def_cfa_offset 16
	pushq	%r15
	.cfi_def_cfa_offset 24
	pushq	%r14
	.cfi_def_cfa_offset 32
	pushq	%r13
	.cfi_def_cfa_offset 40
	pushq	%r12
	.cfi_def_cfa_offset 48
	pushq	%rbx
	.cfi_def_cfa_offset 56
	pushq	%rax
	.cfi_def_cfa_offset 64
	.cfi_offset %rbx, -56
	.cfi_offset %r12, -48
	.cfi_offset %r13, -40
	.cfi_offset %r14, -32
	.cfi_offset %r15, -24
	.cfi_offset %rbp, -16
	movq	%rsi, (%rsp)                    # 8-byte Spill
	testq	%rsi, %rsi
	je	.LBB46_25
# %bb.1:
	movq	%rdx, %rbx
	movq	%rdi, %r15
	xorl	%r12d, %r12d
	jmp	.LBB46_2
	.p2align	4
.LBB46_24:                              #   in Loop: Header=BB46_2 Depth=1
	leaq	1(%r12), %rcx
	leaq	2(%r12), %rdx
	leaq	3(%r12), %rsi
	leaq	4(%r12), %rdi
	leaq	5(%r12), %r8
	leaq	6(%r12), %r9
	incq	%r13
	movq	%r13, 96(%r14)
	movl	%r13d, %r10d
	andl	$16383, %r10d                   # imm = 0x3FFF
	shll	$7, %r10d
	movq	%r12, 128(%rax,%r10)
	addq	$7, %r12
	movq	%rcx, 136(%rax,%r10)
	movq	%rdx, 144(%rax,%r10)
	movq	%rsi, 152(%rax,%r10)
	movq	%rdi, 160(%rax,%r10)
	movq	%r8, 168(%rax,%r10)
	movq	%r9, 176(%rax,%r10)
	movq	%r12, 184(%rax,%r10)
	movq	(%r15), %rax
	movq	%r13, (%rax)
	movq	%rcx, %r12
	cmpq	(%rsp), %rcx                    # 8-byte Folded Reload
	je	.LBB46_25
.LBB46_2:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB46_7 Depth 2
                                        #     Child Loop BB46_11 Depth 2
                                        #       Child Loop BB46_13 Depth 3
                                        #     Child Loop BB46_5 Depth 2
	movq	(%r15), %r14
	movq	96(%r14), %r13
	movq	104(%r14), %rcx
	leaq	-16383(%r13), %rbp
	cmpq	%rcx, %rbp
	setle	%al
	cmpq	%r13, %rcx
	setle	%dl
	testb	%dl, %al
	jne	.LBB46_9
# %bb.3:                                #   in Loop: Header=BB46_2 Depth=1
	leaq	104(%r14), %rax
	movq	72(%r14), %rcx
	movq	80(%r14), %rdx
	cmpq	%rdx, %rcx
	jne	.LBB46_5
	jmp	.LBB46_7
	.p2align	4
.LBB46_22:                              #   in Loop: Header=BB46_7 Depth=2
	movq	(%r15), %r14
	movq	96(%r14), %r13
	movq	104(%r14), %rcx
	leaq	-16383(%r13), %rbp
	leaq	104(%r14), %rax
	cmpq	%rcx, %rbp
	setg	%dl
	cmpq	%r13, %rcx
	setg	%sil
	orb	%dl, %sil
	je	.LBB46_9
# %bb.4:                                #   in Loop: Header=BB46_7 Depth=2
	movq	72(%r14), %rcx
	movq	80(%r14), %rdx
	cmpq	%rdx, %rcx
	je	.LBB46_7
	.p2align	4
.LBB46_5:                               #   Parent Loop BB46_2 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	(%rcx), %rsi
	movq	(%rsi), %rsi
	cmpq	%r13, %rsi
	cmovlq	%rsi, %r13
	addq	$8, %rcx
	cmpq	%rdx, %rcx
	jne	.LBB46_5
.LBB46_7:                               #   Parent Loop BB46_2 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, (%rax)
	cmpq	%r13, %rbp
	jle	.LBB46_8
# %bb.16:                               #   in Loop: Header=BB46_7 Depth=2
	movl	16(%rbx), %eax
	incl	%eax
	movl	%eax, 16(%rbx)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB46_22
# %bb.17:                               #   in Loop: Header=BB46_7 Depth=2
	movq	(%rbx), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB46_26
# %bb.18:                               #   in Loop: Header=BB46_7 Depth=2
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	cmpq	8(%rbx), %rax
	jl	.LBB46_22
	jmp	.LBB46_19
	.p2align	4
.LBB46_8:                               #   in Loop: Header=BB46_2 Depth=1
	movq	(%r15), %r14
	movq	96(%r14), %r13
	movq	104(%r14), %rcx
	leaq	-16383(%r13), %rbp
.LBB46_9:                               #   in Loop: Header=BB46_2 Depth=1
	cmpq	%rcx, %rbp
	jg	.LBB46_11
# %bb.10:                               #   in Loop: Header=BB46_2 Depth=1
	movq	%r14, %rax
	cmpq	%r13, %rcx
	jle	.LBB46_24
	jmp	.LBB46_11
	.p2align	4
.LBB46_15:                              #   in Loop: Header=BB46_11 Depth=2
	callq	sched_yield
.LBB46_11:                              #   Parent Loop BB46_2 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB46_13 Depth 3
	movq	72(%r14), %rcx
	movq	80(%r14), %rdx
	movq	%r13, %rax
	cmpq	%rdx, %rcx
	je	.LBB46_14
# %bb.12:                               #   in Loop: Header=BB46_11 Depth=2
	movq	%r13, %rax
	.p2align	4
.LBB46_13:                              #   Parent Loop BB46_2 Depth=1
                                        #     Parent Loop BB46_11 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movq	(%rcx), %rsi
	movq	(%rsi), %rsi
	cmpq	%rax, %rsi
	cmovlq	%rsi, %rax
	addq	$8, %rcx
	cmpq	%rdx, %rcx
	jne	.LBB46_13
.LBB46_14:                              #   in Loop: Header=BB46_11 Depth=2
	cmpq	%rax, %rbp
	jg	.LBB46_15
# %bb.23:                               #   in Loop: Header=BB46_2 Depth=1
	movq	%rax, 104(%r14)
	movq	(%r15), %rax
	jmp	.LBB46_24
.LBB46_25:
	xorl	%eax, %eax
	addq	$8, %rsp
	.cfi_def_cfa_offset 56
	popq	%rbx
	.cfi_def_cfa_offset 48
	popq	%r12
	.cfi_def_cfa_offset 40
	popq	%r13
	.cfi_def_cfa_offset 32
	popq	%r14
	.cfi_def_cfa_offset 24
	popq	%r15
	.cfi_def_cfa_offset 16
	popq	%rbp
	.cfi_def_cfa_offset 8
	retq
.LBB46_26:
	.cfi_def_cfa_offset 64
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	movq	%rax, %rdi
	xorl	%edx, %edx
	callq	__cxa_throw
.LBB46_19:
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %rbx
.Ltmp1245:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp1246:                              # EH_LABEL
# %bb.20:
	movl	$_ZTISt13runtime_error, %esi
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movq	%rbx, %rdi
	callq	__cxa_throw
.LBB46_21:
.Ltmp1247:                              # EH_LABEL
	movq	%rax, %r14
	movq	%rbx, %rdi
	callq	__cxa_free_exception
	movq	%r14, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end46:
