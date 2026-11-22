
/tmp/bring-cursor-causality/simd-sum:     file format elf64-x86-64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .text:

0000000000407630 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE>:
  407630:	push   r15
  407632:	push   r14
  407634:	push   r13
  407636:	push   r12
  407638:	push   rbx
  407639:	mov    r14,rdx
  40763c:	mov    rbx,rdi
  40763f:	xorps  xmm0,xmm0
  407642:	movaps XMMWORD PTR [rdi],xmm0
  407645:	mov    QWORD PTR [rdi+0x10],0x0
  40764d:	mov    BYTE PTR [rdi+0x18],0x1
  407651:	movaps XMMWORD PTR [rdi+0x20],xmm0
  407655:	test   rdx,rdx
  407658:	je     407763 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x133>
  40765e:	mov    r15,rcx
  407661:	mov    r12,rsi
  407664:	mov    rax,QWORD PTR [rsi+0x10]
  407668:	xor    edx,edx
  40766a:	xor    r13d,r13d
  40766d:	jmp    407684 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x54>
  40766f:	nop
  407670:	inc    rax
  407673:	mov    QWORD PTR [r12+0x10],rax
  407678:	inc    r13
  40767b:	cmp    r13,r14
  40767e:	je     407763 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x133>
  407684:	mov    rcx,QWORD PTR [r12+0x18]
  407689:	cmp    rax,rcx
  40768c:	jg     407695 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x65>
  40768e:	jmp    4076f4 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc4>
  407690:	cmp    rax,rcx
  407693:	jle    4076f0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc0>
  407695:	mov    rax,QWORD PTR [r12]
  407699:	mov    rcx,QWORD PTR [rax]
  40769c:	mov    QWORD PTR [r12+0x18],rcx
  4076a1:	mov    rax,QWORD PTR [r12+0x10]
  4076a6:	cmp    rax,rcx
  4076a9:	jle    4076f0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc0>
  4076ab:	mov    edx,DWORD PTR [r15+0x10]
  4076af:	inc    edx
  4076b1:	mov    DWORD PTR [r15+0x10],edx
  4076b5:	test   edx,0x3ff
  4076bb:	jne    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076bd:	mov    rax,QWORD PTR [r15]
  4076c0:	movzx  eax,BYTE PTR [rax]
  4076c3:	cmp    al,0x1
  4076c5:	je     4077a2 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x172>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    40777c <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x14c>
  4076da:	mov    rax,QWORD PTR [r12+0x10]
  4076df:	mov    rcx,QWORD PTR [r12+0x18]
  4076e4:	jmp    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076e6:	cs nop WORD PTR [rax+rax*1+0x0]
  4076f0:	mov    rdx,QWORD PTR [rbx+0x8]
  4076f4:	mov    rsi,QWORD PTR [r12]
  4076f8:	mov    edi,eax
  4076fa:	and    edi,0x3fff
  407700:	shl    edi,0x7
  407703:	movdqu xmm0,XMMWORD PTR [rsi+rdi*1+0x80]
  40770c:	movdqu xmm1,XMMWORD PTR [rsi+rdi*1+0x90]
  407715:	paddq  xmm0,xmm1
  407719:	movdqu xmm1,XMMWORD PTR [rsi+rdi*1+0xa0]
  407722:	paddq  xmm0,xmm1
  407726:	movdqu xmm1,XMMWORD PTR [rsi+rdi*1+0xb0]
  40772f:	paddq  xmm0,xmm1
  407733:	pshufd xmm1,xmm0,0xee
  407738:	paddq  xmm0,xmm1
  40773c:	movq   r8,xmm0
  407741:	add    rdx,r8
  407744:	mov    QWORD PTR [rbx+0x8],rdx
  407748:	cmp    rax,rcx
  40774b:	jne    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407751:	mov    rax,QWORD PTR [r12+0x8]
  407756:	mov    QWORD PTR [rax],rcx
  407759:	mov    rax,QWORD PTR [r12+0x10]
  40775e:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407763:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  407768:	mov    QWORD PTR [rbx+0x20],rax
  40776c:	mov    QWORD PTR [rbx],r14
  40776f:	mov    rax,rbx
  407772:	pop    rbx
  407773:	pop    r12
  407775:	pop    r13
  407777:	pop    r14
  407779:	pop    r15
  40777b:	ret
  40777c:	mov    edi,0x10
  407781:	call   400420 <__cxa_allocate_exception@plt>
  407786:	mov    r14,rax
  407789:	mov    esi,0x419f1f
  40778e:	mov    rdi,rax
  407791:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  407796:	mov    edx,0x400520
  40779b:	mov    esi,0x420dc0
  4077a0:	jmp    4077b6 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x186>
  4077a2:	mov    edi,0x1
  4077a7:	call   400420 <__cxa_allocate_exception@plt>
  4077ac:	mov    r14,rax
  4077af:	mov    esi,0x419fc0
  4077b4:	xor    edx,edx
  4077b6:	mov    rdi,r14
  4077b9:	call   4006d0 <__cxa_throw@plt>
  4077be:	mov    r15,rax
  4077c1:	mov    rdi,r14
  4077c4:	call   4004a0 <__cxa_free_exception@plt>
  4077c9:	jmp    4077ce <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19e>
  4077cb:	mov    r15,rax
  4077ce:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d3:	je     4077e1 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b1>
  4077d5:	add    rbx,0x28
  4077d9:	mov    rdi,rbx
  4077dc:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077e1:	mov    rdi,r15
  4077e4:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
