
/tmp/bring-cursor-causality/ack-each:     file format elf64-x86-64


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
  407658:	je     407761 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x131>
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
  40767e:	je     407761 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x131>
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
  4076c5:	je     4077a0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x170>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    40777a <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x14a>
  4076da:	mov    rax,QWORD PTR [r12+0x10]
  4076df:	mov    rcx,QWORD PTR [r12+0x18]
  4076e4:	jmp    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076e6:	cs nop WORD PTR [rax+rax*1+0x0]
  4076f0:	mov    rdx,QWORD PTR [rbx+0x8]
  4076f4:	mov    rsi,QWORD PTR [r12]
  4076f8:	mov    edi,eax
  4076fa:	and    edi,0x3fff
  407700:	shl    edi,0x7
  407703:	add    rdx,QWORD PTR [rsi+rdi*1+0x80]
  40770b:	add    rdx,QWORD PTR [rsi+rdi*1+0x88]
  407713:	add    rdx,QWORD PTR [rsi+rdi*1+0x90]
  40771b:	add    rdx,QWORD PTR [rsi+rdi*1+0x98]
  407723:	add    rdx,QWORD PTR [rsi+rdi*1+0xa0]
  40772b:	add    rdx,QWORD PTR [rsi+rdi*1+0xa8]
  407733:	add    rdx,QWORD PTR [rsi+rdi*1+0xb0]
  40773b:	add    rdx,QWORD PTR [rsi+rdi*1+0xb8]
  407743:	mov    QWORD PTR [rbx+0x8],rdx
  407747:	cmp    rax,rcx
  40774a:	mov    rax,QWORD PTR [r12+0x8]
  40774f:	mov    r8,QWORD PTR [r12+0x10]
  407754:	mov    QWORD PTR [rax],r8
  407757:	mov    rax,QWORD PTR [r12+0x10]
  40775c:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407761:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  407766:	mov    QWORD PTR [rbx+0x20],rax
  40776a:	mov    QWORD PTR [rbx],r14
  40776d:	mov    rax,rbx
  407770:	pop    rbx
  407771:	pop    r12
  407773:	pop    r13
  407775:	pop    r14
  407777:	pop    r15
  407779:	ret
  40777a:	mov    edi,0x10
  40777f:	call   400420 <__cxa_allocate_exception@plt>
  407784:	mov    r14,rax
  407787:	mov    esi,0x419f1f
  40778c:	mov    rdi,rax
  40778f:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  407794:	mov    edx,0x400520
  407799:	mov    esi,0x420dc0
  40779e:	jmp    4077b4 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x184>
  4077a0:	mov    edi,0x1
  4077a5:	call   400420 <__cxa_allocate_exception@plt>
  4077aa:	mov    r14,rax
  4077ad:	mov    esi,0x419fc0
  4077b2:	xor    edx,edx
  4077b4:	mov    rdi,r14
  4077b7:	call   4006d0 <__cxa_throw@plt>
  4077bc:	mov    r15,rax
  4077bf:	mov    rdi,r14
  4077c2:	call   4004a0 <__cxa_free_exception@plt>
  4077c7:	jmp    4077cc <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19c>
  4077c9:	mov    r15,rax
  4077cc:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d1:	je     4077df <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1af>
  4077d3:	add    rbx,0x28
  4077d7:	mov    rdi,rbx
  4077da:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077df:	mov    rdi,r15
  4077e2:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
