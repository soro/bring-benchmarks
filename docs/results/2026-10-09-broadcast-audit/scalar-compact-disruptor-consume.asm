
/tmp/bring-broadcast-audit/scalar-compact:     file format elf64-x86-64


Disassembly of section .text:

0000000000407590 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE>:
  407590:	push   r15
  407592:	push   r14
  407594:	push   r13
  407596:	push   r12
  407598:	push   rbx
  407599:	mov    r14,rdx
  40759c:	mov    rbx,rdi
  40759f:	xorps  xmm0,xmm0
  4075a2:	movaps XMMWORD PTR [rdi],xmm0
  4075a5:	mov    QWORD PTR [rdi+0x10],0x0
  4075ad:	mov    BYTE PTR [rdi+0x18],0x1
  4075b1:	movaps XMMWORD PTR [rdi+0x20],xmm0
  4075b5:	test   rdx,rdx
  4075b8:	je     4076c2 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x132>
  4075be:	mov    r15,rcx
  4075c1:	mov    r12,rsi
  4075c4:	mov    rax,QWORD PTR [rsi+0x10]
  4075c8:	xor    edx,edx
  4075ca:	xor    r13d,r13d
  4075cd:	jmp    4075e4 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x54>
  4075cf:	nop
  4075d0:	inc    rax
  4075d3:	mov    QWORD PTR [r12+0x10],rax
  4075d8:	inc    r13
  4075db:	cmp    r13,r14
  4075de:	je     4076c2 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x132>
  4075e4:	mov    rcx,QWORD PTR [r12+0x18]
  4075e9:	cmp    rax,rcx
  4075ec:	jg     4075f5 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x65>
  4075ee:	jmp    407654 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc4>
  4075f0:	cmp    rax,rcx
  4075f3:	jle    407650 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc0>
  4075f5:	mov    rax,QWORD PTR [r12]
  4075f9:	mov    rcx,QWORD PTR [rax]
  4075fc:	mov    QWORD PTR [r12+0x18],rcx
  407601:	mov    rax,QWORD PTR [r12+0x10]
  407606:	cmp    rax,rcx
  407609:	jle    407650 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xc0>
  40760b:	mov    edx,DWORD PTR [r15+0x10]
  40760f:	inc    edx
  407611:	mov    DWORD PTR [r15+0x10],edx
  407615:	test   edx,0x3ff
  40761b:	jne    4075f0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  40761d:	mov    rax,QWORD PTR [r15]
  407620:	movzx  eax,BYTE PTR [rax]
  407623:	cmp    al,0x1
  407625:	je     407701 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x171>
  40762b:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  407630:	cmp    rax,QWORD PTR [r15+0x8]
  407634:	jge    4076db <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x14b>
  40763a:	mov    rax,QWORD PTR [r12+0x10]
  40763f:	mov    rcx,QWORD PTR [r12+0x18]
  407644:	jmp    4075f0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  407646:	cs nop WORD PTR [rax+rax*1+0x0]
  407650:	mov    rdx,QWORD PTR [rbx+0x8]
  407654:	mov    rsi,QWORD PTR [r12]
  407658:	mov    edi,eax
  40765a:	and    edi,0x3fff
  407660:	shl    edi,0x6
  407663:	add    rdx,QWORD PTR [rsi+rdi*1+0x80]
  40766b:	add    rdx,QWORD PTR [rsi+rdi*1+0x88]
  407673:	add    rdx,QWORD PTR [rsi+rdi*1+0x90]
  40767b:	add    rdx,QWORD PTR [rsi+rdi*1+0x98]
  407683:	add    rdx,QWORD PTR [rsi+rdi*1+0xa0]
  40768b:	add    rdx,QWORD PTR [rsi+rdi*1+0xa8]
  407693:	add    rdx,QWORD PTR [rsi+rdi*1+0xb0]
  40769b:	add    rdx,QWORD PTR [rsi+rdi*1+0xb8]
  4076a3:	mov    QWORD PTR [rbx+0x8],rdx
  4076a7:	cmp    rax,rcx
  4076aa:	jne    4075d0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  4076b0:	mov    rax,QWORD PTR [r12+0x8]
  4076b5:	mov    QWORD PTR [rax],rcx
  4076b8:	mov    rax,QWORD PTR [r12+0x10]
  4076bd:	jmp    4075d0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  4076c2:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076c7:	mov    QWORD PTR [rbx+0x20],rax
  4076cb:	mov    QWORD PTR [rbx],r14
  4076ce:	mov    rax,rbx
  4076d1:	pop    rbx
  4076d2:	pop    r12
  4076d4:	pop    r13
  4076d6:	pop    r14
  4076d8:	pop    r15
  4076da:	ret
  4076db:	mov    edi,0x10
  4076e0:	call   400420 <__cxa_allocate_exception@plt>
  4076e5:	mov    r14,rax
  4076e8:	mov    esi,0x419f1f
  4076ed:	mov    rdi,rax
  4076f0:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  4076f5:	mov    edx,0x400520
  4076fa:	mov    esi,0x420dc0
  4076ff:	jmp    407715 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x185>
  407701:	mov    edi,0x1
  407706:	call   400420 <__cxa_allocate_exception@plt>
  40770b:	mov    r14,rax
  40770e:	mov    esi,0x419fc0
  407713:	xor    edx,edx
  407715:	mov    rdi,r14
  407718:	call   4006d0 <__cxa_throw@plt>
  40771d:	mov    r15,rax
  407720:	mov    rdi,r14
  407723:	call   4004a0 <__cxa_free_exception@plt>
  407728:	jmp    40772d <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19d>
  40772a:	mov    r15,rax
  40772d:	cmp    QWORD PTR [rbx+0x28],0x0
  407732:	je     407740 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b0>
  407734:	add    rbx,0x28
  407738:	mov    rdi,rbx
  40773b:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  407740:	mov    rdi,r15
  407743:	call   4006f0 <_Unwind_Resume@plt>
