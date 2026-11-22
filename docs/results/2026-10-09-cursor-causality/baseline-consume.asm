
/tmp/bring-cursor-causality/baseline:     file format elf64-x86-64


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
  407658:	je     407762 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x132>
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
  40767e:	je     407762 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x132>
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
  4076c5:	je     4077a1 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x171>
  4076cb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4076d0:	cmp    rax,QWORD PTR [r15+0x8]
  4076d4:	jge    40777b <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x14b>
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
  40774a:	jne    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407750:	mov    rax,QWORD PTR [r12+0x8]
  407755:	mov    QWORD PTR [rax],rcx
  407758:	mov    rax,QWORD PTR [r12+0x10]
  40775d:	jmp    407670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x40>
  407762:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  407767:	mov    QWORD PTR [rbx+0x20],rax
  40776b:	mov    QWORD PTR [rbx],r14
  40776e:	mov    rax,rbx
  407771:	pop    rbx
  407772:	pop    r12
  407774:	pop    r13
  407776:	pop    r14
  407778:	pop    r15
  40777a:	ret
  40777b:	mov    edi,0x10
  407780:	call   400420 <__cxa_allocate_exception@plt>
  407785:	mov    r14,rax
  407788:	mov    esi,0x419f1f
  40778d:	mov    rdi,rax
  407790:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  407795:	mov    edx,0x400520
  40779a:	mov    esi,0x420dc0
  40779f:	jmp    4077b5 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x185>
  4077a1:	mov    edi,0x1
  4077a6:	call   400420 <__cxa_allocate_exception@plt>
  4077ab:	mov    r14,rax
  4077ae:	mov    esi,0x419fc0
  4077b3:	xor    edx,edx
  4077b5:	mov    rdi,r14
  4077b8:	call   4006d0 <__cxa_throw@plt>
  4077bd:	mov    r15,rax
  4077c0:	mov    rdi,r14
  4077c3:	call   4004a0 <__cxa_free_exception@plt>
  4077c8:	jmp    4077cd <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19d>
  4077ca:	mov    r15,rax
  4077cd:	cmp    QWORD PTR [rbx+0x28],0x0
  4077d2:	je     4077e0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b0>
  4077d4:	add    rbx,0x28
  4077d8:	mov    rdi,rbx
  4077db:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  4077e0:	mov    rdi,r15
  4077e3:	call   4006f0 <_Unwind_Resume@plt>

Disassembly of section .fini:
