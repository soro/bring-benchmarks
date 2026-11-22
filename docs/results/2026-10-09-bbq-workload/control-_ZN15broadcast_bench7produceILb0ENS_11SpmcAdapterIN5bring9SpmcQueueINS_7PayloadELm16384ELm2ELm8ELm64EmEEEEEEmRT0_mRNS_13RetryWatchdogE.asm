_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE
.Lfunc_begin93:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception93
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
	testq	%rsi, %rsi
	je	.LBB150_8
# %bb.1:
	xorl	%r14d, %r14d
	movabsq	$-9223372036854775808, %rbx     # imm = 0x8000000000000000
	jmp	.LBB150_2
	.p2align	4
.LBB150_7:                              #   in Loop: Header=BB150_2 Depth=1
	movq	%rcx, %r14
	cmpq	%rsi, %rcx
	je	.LBB150_8
.LBB150_2:                              # =>This Inner Loop Header: Depth=1
	movq	24(%rdi), %rax
	cmpq	32(%rdi), %rax
	je	.LBB150_3
.LBB150_5:                              #   in Loop: Header=BB150_2 Depth=1
	leaq	1(%r14), %rcx
	leaq	2(%r14), %r9
	leaq	3(%r14), %r10
	leaq	4(%r14), %r11
	leaq	5(%r14), %r15
	leaq	6(%r14), %r12
	movq	(%rdi), %r8
	movq	16(%rdi), %r13
	movl	%eax, %ebp
	andl	$16383, %ebp                    # imm = 0x3FFF
	shll	$6, %ebp
	movq	%r14, (%r13,%rbp)
	addq	$7, %r14
	movq	%rcx, 8(%r13,%rbp)
	movq	%r9, 16(%r13,%rbp)
	movq	%r10, 24(%r13,%rbp)
	movq	%r11, 32(%r13,%rbp)
	movq	%r15, 40(%r13,%rbp)
	movq	%r12, 48(%r13,%rbp)
	movq	%r14, 56(%r13,%rbp)
	incq	%rax
	movq	%rax, 24(%rdi)
	movq	%rax, (%r8)
	testb	$7, %al
	jne	.LBB150_7
# %bb.6:                                #   in Loop: Header=BB150_2 Depth=1
	movq	%rax, 64(%r8)
	jmp	.LBB150_7
.LBB150_3:                              #   in Loop: Header=BB150_2 Depth=1
	movq	(%rdi), %rcx
	shrl	$13, %eax
	andl	$1, %eax
	movl	%eax, %r8d
	shll	$6, %r8d
	movq	128(%rcx,%r8), %r9
	negq	%r9
	jo	.LBB150_4
# %bb.9:                                #   in Loop: Header=BB150_2 Depth=1
	movl	16(%rdx), %eax
	incl	%eax
	movl	%eax, 16(%rdx)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB150_2
# %bb.10:                               #   in Loop: Header=BB150_2 Depth=1
	movq	(%rdx), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB150_15
# %bb.11:                               #   in Loop: Header=BB150_2 Depth=1
	movq	%rdi, %r12
	movq	%rsi, %r15
	movq	%rdx, %r13
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	%r13, %rdx
	cmpq	8(%r13), %rax
	movq	%r15, %rsi
	movq	%r12, %rdi
	jl	.LBB150_2
	jmp	.LBB150_12
.LBB150_4:                              #   in Loop: Header=BB150_2 Depth=1
	addq	%rcx, %r8
	addq	$128, %r8
	subq	$-128, %rcx
	xorl	$1, %eax
	shll	$6, %eax
	lock		orq	%rbx, (%rcx,%rax)
	movq	24(%rdi), %rax
	movq	%rax, 8(%r8)
	movq	$0, (%r8)
	addq	$8192, 32(%rdi)                 # imm = 0x2000
	movq	24(%rdi), %rax
	jmp	.LBB150_5
.LBB150_8:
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
.LBB150_15:
	.cfi_def_cfa_offset 64
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	movq	%rax, %rdi
	xorl	%edx, %edx
	callq	__cxa_throw
.LBB150_12:
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %rbx
.Ltmp2365:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp2366:                              # EH_LABEL
# %bb.13:
	movl	$_ZTISt13runtime_error, %esi
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movq	%rbx, %rdi
	callq	__cxa_throw
.LBB150_14:
.Ltmp2367:                              # EH_LABEL
	movq	%rax, %r14
	movq	%rbx, %rdi
	callq	__cxa_free_exception
	movq	%r14, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end150:
