
/tmp/bring-cursor-causality/private-load:     file format elf64-x86-64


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
  407658:	je     407767 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x137>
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
  40767e:	je     407767 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x137>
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
  4076c5:	je     4077a6 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x176>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    407780 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x150>
  4076da:	mov    rax,QWORD PTR [r12+0x10]
  4076df:	mov    rcx,QWORD PTR [r12+0x18]
  4076e4:	jmp    407690 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x60>
  4076e6:	cs nop WORD PTR [rax+rax*1+0x0]
  4076f0:	mov    rdx,QWORD PTR [rbx+0x8]
  4076f4:	mov    rsi,QWORD PTR [r12]
  4076f8:	mov    r8,QWORD PTR [r12+0x10]
  4076fd:	mov    edi,eax
  4076ff:	and    edi,0x3fff
  407705:	shl    edi,0x7
  407708:	add    rdx,QWORD PTR [rsi+rdi*1+0x80]
  407710:	add    rdx,QWORD PTR [rsi+rdi*1+0x88]
  407718:	add    rdx,QWORD PTR [rsi+rdi*1+0x90]
  407720:	add    rdx,QWORD PTR [rsi+rdi*1+0x98]
  407728:	add    rdx,QWORD PTR [rsi+rdi*1+0xa0]
  407730:	add    rdx,QWORD PTR [rsi+rdi*1+0xa8]
  407738:	add    rdx,QWORD PTR [rsi+rdi*1+0xb0]
  407740:	add    rdx,QWORD PTR [rsi+rdi*1+0xb8]
  407748:	mov    QWORD PTR [rbx+0x8],rdx
  40774c:	cmp    rax,rcx
  40774f:	jne    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407755:	mov    rax,QWORD PTR [r12+0x8]
  40775a:	mov    QWORD PTR [rax],rcx
  40775d:	mov    rax,QWORD PTR [r12+0x10]
  407762:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407767:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40776c:	mov    QWORD PTR [rbx+0x20],rax
  407770:	mov    QWORD PTR [rbx],r14
  407773:	mov    rax,rbx
  407776:	pop    rbx
  407777:	pop    r12
  407779:	pop    r13
  40777b:	pop    r14
  40777d:	pop    r15
  40777f:	ret
  407780:	mov    edi,0x10
  407785:	call   400420 <__cxa_allocate_exception@plt>
  40778a:	mov    r14,rax
  40778d:	mov    esi,0x419f1f
  407792:	mov    rdi,rax
  407795:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40779a:	mov    edx,0x400520
  40779f:	mov    esi,0x420dc0
  4077a4:	jmp    4077ba <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x18a>
  4077a6:	mov    edi,0x1
  4077ab:	call   400420 <__cxa_allocate_exception@plt>
  4077b0:	mov    r14,rax
  4077b3:	mov    esi,0x419fc0
  4077b8:	xor    edx,edx
  4077ba:	mov    rdi,r14
  4077bd:	call   4006d0 <__cxa_throw@plt>
  4077c2:	mov    r15,rax
  4077c5:	mov    rdi,r14
  4077c8:	call   4004a0 <__cxa_free_exception@plt>
  4077cd:	jmp    4077d2 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1a2>
  4077cf:	mov    r15,rax
  4077d2:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d7:	je     4077e5 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b5>
  4077d9:	add    rbx,0x28
  4077dd:	mov    rdi,rbx
  4077e0:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077e5:	mov    rdi,r15
  4077e8:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
