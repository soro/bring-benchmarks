_ZN15broadcast_bench7consumeILb0EN10BbqAdapterILm8192EE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE: # @_ZN15broadcast_bench7consumeILb0EN10BbqAdapterILm8192EE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE
.Lfunc_begin83:
	.cfi_startproc
	.cfi_personality 3, __gxx_personality_v0
	.cfi_lsda 3, .Lexception83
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
	xorps	%xmm0, %xmm0
	movaps	%xmm0, (%rdi)
	movq	$0, 16(%rdi)
	movb	$1, 24(%rdi)
	movq	%rdi, (%rsp)                    # 8-byte Spill
	movaps	%xmm0, 32(%rdi)
	testq	%rdx, %rdx
	je	.LBB127_13
# %bb.1:
	movq	%rsi, %r12
	xorl	%ebp, %ebp
	movabsq	$17592186044416, %r15           # imm = 0x100000000000
	.p2align	4
.LBB127_2:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB127_3 Depth 2
	movq	%rcx, %rbx
	movq	(%r12), %r13
.LBB127_3:                              #   Parent Loop BB127_2 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	64(%r13), %rcx
	movq	64(%rcx), %rax
	movq	%rax, %rdx
	shrq	$57, %rdx
	je	.LBB127_6
# %bb.4:                                #   in Loop: Header=BB127_3 Depth=2
.Ltmp2162:                              # EH_LABEL
	movq	%r13, %rdi
	callq	_ZN3PEX3BBQ4SPSC5QueueIN15broadcast_bench7PayloadELm16384ELm2EE12cons_advanceEv
.Ltmp2163:                              # EH_LABEL
# %bb.5:                                #   in Loop: Header=BB127_3 Depth=2
	testq	%rax, %rax
	jne	.LBB127_3
	jmp	.LBB127_8
	.p2align	4
.LBB127_6:                              #   in Loop: Header=BB127_2 Depth=1
	movq	(%rcx), %rdx
	shrq	$44, %rdx
	movq	%rax, %rcx
	shrq	$44, %rcx
	cmpl	%ecx, %edx
	je	.LBB127_8
# %bb.7:                                #   in Loop: Header=BB127_2 Depth=1
	movq	64(%r13), %rdx
	shll	$6, %ecx
	addq	%r15, %rax
	movaps	128(%rdx,%rcx), %xmm0
	movaps	144(%rdx,%rcx), %xmm1
	movaps	160(%rdx,%rcx), %xmm2
	movaps	176(%rdx,%rcx), %xmm3
	movq	%rax, 64(%rdx)
	#APP
	#NO_APP
	incq	%rbp
	cmpq	%r14, %rbp
	movq	%rbx, %rcx
	jne	.LBB127_2
	jmp	.LBB127_13
.LBB127_8:                              #   in Loop: Header=BB127_2 Depth=1
	movq	%rbx, %rcx
	movl	16(%rbx), %eax
	incl	%eax
	movl	%eax, 16(%rbx)
	testl	$1023, %eax                     # imm = 0x3FF
	jne	.LBB127_2
# %bb.9:                                #   in Loop: Header=BB127_2 Depth=1
	movq	(%rcx), %rax
	movzbl	(%rax), %eax
	cmpb	$1, %al
	je	.LBB127_14
# %bb.10:                               #   in Loop: Header=BB127_2 Depth=1
	movq	%rcx, %rbx
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	%rbx, %rcx
	cmpq	8(%rbx), %rax
	jl	.LBB127_2
# %bb.11:
	movl	$16, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
.Ltmp2165:                              # EH_LABEL
	movl	$.L.str.52, %esi
	movq	%rax, %rdi
	callq	_ZNSt13runtime_errorC1EPKc
.Ltmp2166:                              # EH_LABEL
# %bb.12:
	movl	$_ZNSt13runtime_errorD1Ev, %edx
	movl	$_ZTISt13runtime_error, %esi
	jmp	.LBB127_15
.LBB127_13:
	callq	_ZNSt6chrono3_V212steady_clock3nowEv
	movq	(%rsp), %rcx                    # 8-byte Reload
	movq	%rax, 32(%rcx)
	movq	%r14, (%rcx)
	movq	%rcx, %rax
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
.LBB127_14:
	.cfi_def_cfa_offset 64
	movl	$1, %edi
	callq	__cxa_allocate_exception
	movq	%rax, %r14
	movl	$_ZTIN15broadcast_bench9CancelledE, %esi
	xorl	%edx, %edx
.LBB127_15:
.Ltmp2168:                              # EH_LABEL
	movq	%r14, %rdi
	callq	__cxa_throw
.Ltmp2169:                              # EH_LABEL
# %bb.16:
.LBB127_17:
.Ltmp2167:                              # EH_LABEL
	movq	%rax, %r15
	movq	%r14, %rdi
	callq	__cxa_free_exception
	jmp	.LBB127_21
.LBB127_18:
.Ltmp2170:                              # EH_LABEL
	jmp	.LBB127_20
.LBB127_19:
.Ltmp2164:                              # EH_LABEL
.LBB127_20:
	movq	%rax, %r15
.LBB127_21:
	movq	(%rsp), %rax                    # 8-byte Reload
	cmpq	$0, 40(%rax)
	je	.LBB127_23
# %bb.22:
	movq	(%rsp), %rdi                    # 8-byte Reload
	addq	$40, %rdi
	callq	_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv
.LBB127_23:
	movq	%r15, %rdi
	callq	_Unwind_Resume@PLT
.Lfunc_end127:
