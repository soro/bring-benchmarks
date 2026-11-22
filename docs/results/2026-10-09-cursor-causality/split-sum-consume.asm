
/tmp/bring-cursor-causality/split-sum:     file format elf64-x86-64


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
  407658:	je     407768 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x138>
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
  40767e:	je     407768 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x138>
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
  4076c5:	je     4077a7 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x177>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    407781 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x151>
  4076da:	mov    rax,QWORD PTR [r12+0x10]
  4076df:	mov    rcx,QWORD PTR [r12+0x18]
  4076e4:	jmp    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076e6:	cs nop WORD PTR [rax+rax*1+0x0]
  4076f0:	mov    rdx,QWORD PTR [rbx+0x8]
  4076f4:	mov    rsi,QWORD PTR [r12]
  4076f8:	mov    edi,eax
  4076fa:	and    edi,0x3fff
  407700:	shl    edi,0x7
  407703:	mov    r8,QWORD PTR [rsi+rdi*1+0x80]
  40770b:	add    r8,QWORD PTR [rsi+rdi*1+0x88]
  407713:	add    r8,QWORD PTR [rsi+rdi*1+0x90]
  40771b:	add    r8,QWORD PTR [rsi+rdi*1+0x98]
  407723:	mov    r9,QWORD PTR [rsi+rdi*1+0xa0]
  40772b:	add    r9,QWORD PTR [rsi+rdi*1+0xa8]
  407733:	add    r9,QWORD PTR [rsi+rdi*1+0xb0]
  40773b:	add    r9,QWORD PTR [rsi+rdi*1+0xb8]
  407743:	add    rdx,r8
  407746:	add    rdx,r9
  407749:	mov    QWORD PTR [rbx+0x8],rdx
  40774d:	cmp    rax,rcx
  407750:	jne    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407756:	mov    rax,QWORD PTR [r12+0x8]
  40775b:	mov    QWORD PTR [rax],rcx
  40775e:	mov    rax,QWORD PTR [r12+0x10]
  407763:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407768:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40776d:	mov    QWORD PTR [rbx+0x20],rax
  407771:	mov    QWORD PTR [rbx],r14
  407774:	mov    rax,rbx
  407777:	pop    rbx
  407778:	pop    r12
  40777a:	pop    r13
  40777c:	pop    r14
  40777e:	pop    r15
  407780:	ret
  407781:	mov    edi,0x10
  407786:	call   400420 <__cxa_allocate_exception@plt>
  40778b:	mov    r14,rax
  40778e:	mov    esi,0x419f1f
  407793:	mov    rdi,rax
  407796:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40779b:	mov    edx,0x400520
  4077a0:	mov    esi,0x420dc0
  4077a5:	jmp    4077bb <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x18b>
  4077a7:	mov    edi,0x1
  4077ac:	call   400420 <__cxa_allocate_exception@plt>
  4077b1:	mov    r14,rax
  4077b4:	mov    esi,0x419fc0
  4077b9:	xor    edx,edx
  4077bb:	mov    rdi,r14
  4077be:	call   4006d0 <__cxa_throw@plt>
  4077c3:	mov    r15,rax
  4077c6:	mov    rdi,r14
  4077c9:	call   4004a0 <__cxa_free_exception@plt>
  4077ce:	jmp    4077d3 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1a3>
  4077d0:	mov    r15,rax
  4077d3:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d8:	je     4077e6 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b6>
  4077da:	add    rbx,0x28
  4077de:	mov    rdi,rbx
  4077e1:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077e6:	mov    rdi,r15
  4077e9:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
