
/tmp/bring-cursor-causality/cursor-load:     file format elf64-x86-64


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
  407658:	je     407765 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x135>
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
  40767e:	je     407765 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x135>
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
  4076c5:	je     4077a4 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x174>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    40777e <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x14e>
  4076da:	mov    rax,QWORD PTR [r12+0x10]
  4076df:	mov    rcx,QWORD PTR [r12+0x18]
  4076e4:	jmp    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076e6:	cs nop WORD PTR [rax+rax*1+0x0]
  4076f0:	mov    rdx,QWORD PTR [rbx+0x8]
  4076f4:	mov    rsi,QWORD PTR [r12]
  4076f8:	mov    r8,QWORD PTR [rsi]
  4076fb:	mov    edi,eax
  4076fd:	and    edi,0x3fff
  407703:	shl    edi,0x7
  407706:	add    rdx,QWORD PTR [rsi+rdi*1+0x80]
  40770e:	add    rdx,QWORD PTR [rsi+rdi*1+0x88]
  407716:	add    rdx,QWORD PTR [rsi+rdi*1+0x90]
  40771e:	add    rdx,QWORD PTR [rsi+rdi*1+0x98]
  407726:	add    rdx,QWORD PTR [rsi+rdi*1+0xa0]
  40772e:	add    rdx,QWORD PTR [rsi+rdi*1+0xa8]
  407736:	add    rdx,QWORD PTR [rsi+rdi*1+0xb0]
  40773e:	add    rdx,QWORD PTR [rsi+rdi*1+0xb8]
  407746:	mov    QWORD PTR [rbx+0x8],rdx
  40774a:	cmp    rax,rcx
  40774d:	jne    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407753:	mov    rax,QWORD PTR [r12+0x8]
  407758:	mov    QWORD PTR [rax],rcx
  40775b:	mov    rax,QWORD PTR [r12+0x10]
  407760:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407765:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40776a:	mov    QWORD PTR [rbx+0x20],rax
  40776e:	mov    QWORD PTR [rbx],r14
  407771:	mov    rax,rbx
  407774:	pop    rbx
  407775:	pop    r12
  407777:	pop    r13
  407779:	pop    r14
  40777b:	pop    r15
  40777d:	ret
  40777e:	mov    edi,0x10
  407783:	call   400420 <__cxa_allocate_exception@plt>
  407788:	mov    r14,rax
  40778b:	mov    esi,0x419f1f
  407790:	mov    rdi,rax
  407793:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  407798:	mov    edx,0x400520
  40779d:	mov    esi,0x420dc0
  4077a2:	jmp    4077b8 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x188>
  4077a4:	mov    edi,0x1
  4077a9:	call   400420 <__cxa_allocate_exception@plt>
  4077ae:	mov    r14,rax
  4077b1:	mov    esi,0x419fc0
  4077b6:	xor    edx,edx
  4077b8:	mov    rdi,r14
  4077bb:	call   4006d0 <__cxa_throw@plt>
  4077c0:	mov    r15,rax
  4077c3:	mov    rdi,r14
  4077c6:	call   4004a0 <__cxa_free_exception@plt>
  4077cb:	jmp    4077d0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1a0>
  4077cd:	mov    r15,rax
  4077d0:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d5:	je     4077e3 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b3>
  4077d7:	add    rbx,0x28
  4077db:	mov    rdi,rbx
  4077de:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077e3:	mov    rdi,r15
  4077e6:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
