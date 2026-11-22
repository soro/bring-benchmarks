_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE
.Lfunc_begin96:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception96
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
	movq	%rdx, %r14
	movq	%rdi, %rbx
	pxor	%xmm0, %xmm0
	movdqa	%xmm0, (%rdi)
	movq	$0, 16(%rdi)
	movb	$1, 24(%rdi)
	movdqa	%xmm0, 32(%rdi)
	testq	%rdx, %rdx
	je	.LBB157_11
# %bb.1:
	movq	24(%rsi), %rax
	movq	40(%rsi), %rdx
	xorl	%r15d, %r15d
	movl	$8192, %r12d                    # imm = 0x2000
	.p2align	4
.LBB157_2:                              # =>This Inner Loop Header: Depth=1
	cmpq	%rdx, %rax
	je	.LBB157_3
.LBB157_10:                             #   in Loop: Header=BB157_2 Depth=1
	movq	16(%rsi), %rdi
	movl	%eax, %r8d
	andl	$16383, %r8d                    # imm = 0x3FFF
	shll	$6, %r8d
	movdqu	(%rdi,%r8), %xmm0
	movdqu	16(%rdi,%r8), %xmm1
	movdqu	32(%rdi,%r8), %xmm2
	paddq	%xmm0, %xmm2
	movdqu	48(%rdi,%r8), %xmm0
	paddq	%xmm1, %xmm0
	paddq	%xmm2, %xmm0
	pshufd	$238, %xmm0, %xmm1              # xmm1 = xmm0[2,3,2,3]
	paddq	%xmm0, %xmm1
	movq	%xmm1, %rdi
	addq	%rdi, 8(%rbx)
	incq	%rax
	movq	%rax, 24(%rsi)
	incq	%r15
	cmpq	%r14, %r15
	jne	.LBB157_2
	jmp	.LBB157_11
.LBB157_3:                              #   in Loop: Header=BB157_2 Depth=1
	movq	32(%rsi), %rdi
	cmpq	%rdi, %rax
	jne	.LBB157_7
# %bb.4:                                #   in Loop: Header=BB157_2 Depth=1
	movq	(%rsi), %rdx
	movq	64(%rdx), %rdi
	movq	%rax, %r8
	subq	%rdi, %r8
	cmpq	$-16385, %r8                    # imm = 0xBFFF
	ja	.LBB157_6
# %bb.5:                                #   in Loop: Header=BB157_2 Depth=1
	movq	(%rdx), %rdi
	subq	%rdi, %rax
	cmpq	$-16384, %rax                   # imm = 0xC000
	jae	.LBB157_6
# %bb.12:                               #   in Loop: Header=BB157_2 Depth=1
	movl	16(%rcx), %eax
	incl	%eax
	movl	%eax, 16(%rcx)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB157_21
# %bb.13:                               #   in Loop: Header=BB157_2 Depth=1
	movq	(%rcx), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB157_14
# %bb.15:                               #   in Loop: Header=BB157_2 Depth=1
	movq	%rsi, %r13
	movq	%rcx, %rbp
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	%rbp, %rcx
	cmpq	8(%rbp), %rax
	movq	%r13, %rsi
	jge	.LBB157_16
.LBB157_21:                             #   in Loop: Header=BB157_2 Depth=1
	movq	24(%rsi), %rax
	movq	40(%rsi), %rdx
	jmp	.LBB157_2
.LBB157_6:                              #   in Loop: Header=BB157_2 Depth=1
	movq	%rdi, 32(%rsi)
	movq	24(%rsi), %rax
.LBB157_7:                              #   in Loop: Header=BB157_2 Depth=1
	movq	48(%rsi), %rdx
	cmpq	%rdx, %rax
	jne	.LBB157_9
# %bb.8:                                #   in Loop: Header=BB157_2 Depth=1
	movq	(%rsi), %rdx
	leal	-1(%rax), %edi
	shrl	$7, %eax
	andl	$64, %eax
	lock		incq	128(%rdx,%rax)
	shrl	$7, %edi
	andl	$64, %edi
	lock		decq	128(%rdx,%rdi)
	movq	48(%rsi), %rdx
	addq	%r12, %rdx
	movq	%rdx, 48(%rsi)
	movq	24(%rsi), %rax
	movq	32(%rsi), %rdi
.LBB157_9:                              #   in Loop: Header=BB157_2 Depth=1
	subq	%rax, %rdi
	subq	%rax, %rdx
	cmpq	%rdi, %rdx
	cmovaeq	%rdi, %rdx
	addq	%rax, %rdx
	movq	%rdx, 40(%rsi)
	jmp	.LBB157_10
.LBB157_11:
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	%rax, 32(%rbx)
	movq	%r14, (%rbx)
	movq	%rbx, %rax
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
.LBB157_14:
	.cfi_def_cfa_offset 64
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	xorl	%edx, %edx
	jmp	.LBB157_18
.LBB157_16:
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
.Ltmp2389:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp2390:                              # EH_LABEL
# %bb.17:
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movl	$_ZTISt13runtime_error, %esi
.LBB157_18:
.Ltmp2392:                              # EH_LABEL
	movq	%r14, %rdi
	callq	__cxa_throw
.Ltmp2393:                              # EH_LABEL
# %bb.19:
.LBB157_20:
.Ltmp2391:                              # EH_LABEL
	movq	%rax, %r15
	movq	%r14, %rdi
	callq	__cxa_free_exception
	jmp	.LBB157_23
.LBB157_22:
.Ltmp2394:                              # EH_LABEL
	movq	%rax, %r15
.LBB157_23:
	cmpq	$0, 40(%rbx)
	je	.LBB157_25
# %bb.24:
	addq	$40, %rbx
	movq	%rbx, %rdi
	callq	_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv
.LBB157_25:
	movq	%r15, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end157:
