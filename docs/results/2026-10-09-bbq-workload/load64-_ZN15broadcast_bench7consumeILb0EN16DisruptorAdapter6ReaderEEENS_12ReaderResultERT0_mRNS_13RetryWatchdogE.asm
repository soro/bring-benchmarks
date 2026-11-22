_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE
.Lfunc_begin31:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception31
# %bb.0:
	pushq	%r15
	.cfi_def_cfa_offset 16
	pushq	%r14
	.cfi_def_cfa_offset 24
	pushq	%r13
	.cfi_def_cfa_offset 32
	pushq	%r12
	.cfi_def_cfa_offset 40
	pushq	%rbx
	.cfi_def_cfa_offset 48
	.cfi_offset %rbx, -48
	.cfi_offset %r12, -40
	.cfi_offset %r13, -32
	.cfi_offset %r14, -24
	.cfi_offset %r15, -16
	movq	%rdx, %r14
	movq	%rdi, %rbx
	xorps	%xmm0, %xmm0
	movaps	%xmm0, (%rdi)
	movq	$0, 16(%rdi)
	movb	$1, 24(%rdi)
	movaps	%xmm0, 32(%rdi)
	testq	%rdx, %rdx
	je	.LBB51_7
# %bb.1:
	movq	%rcx, %r15
	movq	%rsi, %r12
	movq	16(%rsi), %rax
	xorl	%r13d, %r13d
	cmpq	24(%r12), %rax
	jg	.LBB51_3
	jmp	.LBB51_4
	.p2align	4
.LBB51_6:                               #   in Loop: Header=BB51_4 Depth=1
	incq	%rax
	movq	%rax, 16(%r12)
	incq	%r13
	cmpq	%r14, %r13
	je	.LBB51_7
# %bb.2:                                #   in Loop: Header=BB51_4 Depth=1
	cmpq	24(%r12), %rax
	jle	.LBB51_4
.LBB51_3:                               # =>This Inner Loop Header: Depth=1
	movq	(%r12), %rax
	movq	(%rax), %rcx
	movq	%rcx, 24(%r12)
	movq	16(%r12), %rax
	cmpq	%rcx, %rax
	jle	.LBB51_4
# %bb.8:                                #   in Loop: Header=BB51_3 Depth=1
	movl	16(%r15), %eax
	incl	%eax
	movl	%eax, 16(%r15)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB51_3
# %bb.9:                                #   in Loop: Header=BB51_3 Depth=1
	movq	(%r15), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB51_10
# %bb.11:                               #   in Loop: Header=BB51_3 Depth=1
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	cmpq	8(%r15), %rax
	jge	.LBB51_13
# %bb.12:                               #   in Loop: Header=BB51_3 Depth=1
	movq	16(%r12), %rax
	cmpq	24(%r12), %rax
	jg	.LBB51_3
.LBB51_4:                               # =>This Inner Loop Header: Depth=1
	movq	(%r12), %rcx
	andl	$16383, %eax                    # imm = 0x3FFF
	shll	$7, %eax
	movaps	128(%rcx,%rax), %xmm0
	movaps	144(%rcx,%rax), %xmm1
	movaps	160(%rcx,%rax), %xmm2
	movaps	176(%rcx,%rax), %xmm3
	#APP
	#NO_APP
	movq	16(%r12), %rax
	cmpq	24(%r12), %rax
	jne	.LBB51_6
# %bb.5:                                #   in Loop: Header=BB51_4 Depth=1
	movq	8(%r12), %rcx
	movq	%rax, (%rcx)
	movq	16(%r12), %rax
	jmp	.LBB51_6
.LBB51_7:
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	%rax, 32(%rbx)
	movq	%r14, (%rbx)
	movq	%rbx, %rax
	popq	%rbx
	.cfi_def_cfa_offset 40
	popq	%r12
	.cfi_def_cfa_offset 32
	popq	%r13
	.cfi_def_cfa_offset 24
	popq	%r14
	.cfi_def_cfa_offset 16
	popq	%r15
	.cfi_def_cfa_offset 8
	retq
.LBB51_13:
	.cfi_def_cfa_offset 48
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
.Ltmp1269:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp1270:                              # EH_LABEL
# %bb.14:
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movl	$_ZTISt13runtime_error, %esi
	jmp	.LBB51_15
.LBB51_10:
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	xorl	%edx, %edx
.LBB51_15:
.Ltmp1272:                              # EH_LABEL
	movq	%r14, %rdi
	callq	__cxa_throw
.Ltmp1273:                              # EH_LABEL
# %bb.16:
.LBB51_17:
.Ltmp1271:                              # EH_LABEL
	movq	%rax, %r15
	movq	%r14, %rdi
	callq	__cxa_free_exception
	jmp	.LBB51_19
.LBB51_18:
.Ltmp1274:                              # EH_LABEL
	movq	%rax, %r15
.LBB51_19:
	cmpq	$0, 40(%rbx)
	je	.LBB51_21
# %bb.20:
	addq	$40, %rbx
	movq	%rbx, %rdi
	callq	_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv
.LBB51_21:
	movq	%r15, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end51:
