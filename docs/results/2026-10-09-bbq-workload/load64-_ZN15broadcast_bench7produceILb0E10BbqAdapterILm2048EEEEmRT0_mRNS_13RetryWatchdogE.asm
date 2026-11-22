_ZN15broadcast_bench7produceILb0E10BbqAdapterILm2048EEEEmRT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7produceILb0E10BbqAdapterILm2048EEEEmRT0_mRNS_13RetryWatchdogE
.Lfunc_begin67:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception67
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
	subq	$40, %rsp
	.cfi_def_cfa_offset 96
	.cfi_offset %rbx, -56
	.cfi_offset %r12, -48
	.cfi_offset %r13, -40
	.cfi_offset %r14, -32
	.cfi_offset %r15, -24
	.cfi_offset %rbp, -16
	testq	%rsi, %rsi
	je	.LBB103_13
# %bb.1:
	xorl	%r12d, %r12d
	movabsq	$17592186044416, %r9            # imm = 0x100000000000
	jmp	.LBB103_2
	.p2align	4
.LBB103_3:                              #   Parent Loop BB103_2 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB103_4 Depth 3
	movq	(%rdi), %rbx
.LBB103_4:                              #   Parent Loop BB103_2 Depth=1
                                        #     Parent Loop BB103_3 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movq	(%rbx), %rcx
	movq	(%rcx), %rax
	movq	%rax, %r8
	shrq	$55, %r8
	je	.LBB103_12
# %bb.5:                                #   in Loop: Header=BB103_4 Depth=3
	movq	%rdi, 24(%rsp)                  # 8-byte Spill
	movq	%rbx, %rdi
	movq	%rdx, 8(%rsp)                   # 8-byte Spill
	movq	%rsi, 16(%rsp)                  # 8-byte Spill
	callq	_ZN3PEX3BBQ4SPSC5QueueIN15broadcast_bench7PayloadELm16384ELm8EE12prod_advanceEv
	leaq	6(%r12), %r11
	leaq	5(%r12), %r10
	movabsq	$17592186044416, %r9            # imm = 0x100000000000
	movq	24(%rsp), %rdi                  # 8-byte Reload
	movq	16(%rsp), %rsi                  # 8-byte Reload
	movq	8(%rsp), %rdx                   # 8-byte Reload
	testb	%al, %al
	jne	.LBB103_4
# %bb.6:                                #   in Loop: Header=BB103_3 Depth=2
	movl	16(%rdx), %eax
	incl	%eax
	movl	%eax, 16(%rdx)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB103_3
# %bb.7:                                #   in Loop: Header=BB103_3 Depth=2
	movq	(%rdx), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB103_14
# %bb.8:                                #   in Loop: Header=BB103_3 Depth=2
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	8(%rsp), %rdx                   # 8-byte Reload
	cmpq	8(%rdx), %rax
	movq	16(%rsp), %rsi                  # 8-byte Reload
	movq	24(%rsp), %rdi                  # 8-byte Reload
	movabsq	$17592186044416, %r9            # imm = 0x100000000000
	leaq	5(%r12), %r10
	leaq	6(%r12), %r11
	jl	.LBB103_3
	jmp	.LBB103_9
	.p2align	4
.LBB103_12:                             #   in Loop: Header=BB103_2 Depth=1
	movq	%rax, %r8
	shrq	$44, %r8
	shll	$6, %r8d
	movq	%r12, 128(%rcx,%r8)
	movq	%r15, 136(%rcx,%r8)
	movq	%r13, 144(%rcx,%r8)
	movq	%rbp, 152(%rcx,%r8)
	movq	%r14, 160(%rcx,%r8)
	movq	%r10, 168(%rcx,%r8)
	movq	%r11, 176(%rcx,%r8)
	movq	32(%rsp), %r10                  # 8-byte Reload
	movq	%r10, 184(%rcx,%r8)
	movq	(%rbx), %rcx
	addq	%r9, %rax
	movq	%rax, (%rcx)
	movq	%r15, %r12
	cmpq	%rsi, %r15
	je	.LBB103_13
.LBB103_2:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB103_3 Depth 2
                                        #       Child Loop BB103_4 Depth 3
	leaq	1(%r12), %r15
	leaq	2(%r12), %r13
	leaq	3(%r12), %rbp
	leaq	4(%r12), %r14
	leaq	5(%r12), %r10
	leaq	6(%r12), %r11
	leaq	7(%r12), %rax
	movq	%rax, 32(%rsp)                  # 8-byte Spill
	jmp	.LBB103_3
.LBB103_13:
	xorl	%eax, %eax
	addq	$40, %rsp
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
.LBB103_9:
	.cfi_def_cfa_offset 96
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %rbx
.Ltmp1914:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp1915:                              # EH_LABEL
# %bb.10:
	movl	$_ZTISt13runtime_error, %esi
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movq	%rbx, %rdi
	callq	__cxa_throw
.LBB103_14:
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	movq	%rax, %rdi
	xorl	%edx, %edx
	callq	__cxa_throw
.LBB103_11:
.Ltmp1916:                              # EH_LABEL
	movq	%rax, %r14
	movq	%rbx, %rdi
	callq	__cxa_free_exception
	movq	%r14, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end103:
