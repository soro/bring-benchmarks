
/tmp/bring-broadcast-audit/light-native:     file format elf64-x86-64


Disassembly of section .text:

00000000004085d0 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE>:
  4085d0:	push   rbp
  4085d1:	push   r15
  4085d3:	push   r14
  4085d5:	push   r13
  4085d7:	push   r12
  4085d9:	push   rbx
  4085da:	push   rax
  4085db:	mov    r14,rdx
  4085de:	mov    rbx,rdi
  4085e1:	pxor   xmm0,xmm0
  4085e5:	movdqa XMMWORD PTR [rdi],xmm0
  4085e9:	mov    QWORD PTR [rdi+0x10],0x0
  4085f1:	mov    BYTE PTR [rdi+0x18],0x1
  4085f5:	movdqa XMMWORD PTR [rdi+0x20],xmm0
  4085fa:	mov    r13,QWORD PTR fs:0x0
  408603:	movdqu XMMWORD PTR fs:0xfffffffffffffff0,xmm0
  40860d:	movdqu XMMWORD PTR fs:0xffffffffffffffe0,xmm0
  408617:	movdqu XMMWORD PTR fs:0xffffffffffffffd0,xmm0
  408621:	movdqu XMMWORD PTR fs:0xffffffffffffffc0,xmm0
  40862b:	movdqu XMMWORD PTR fs:0xffffffffffffffb0,xmm0
  408635:	movdqu XMMWORD PTR fs:0xffffffffffffffa0,xmm0
  40863f:	movdqu XMMWORD PTR fs:0xffffffffffffff90,xmm0
  408649:	movdqu XMMWORD PTR fs:0xffffffffffffff80,xmm0
  408653:	test   rdx,rdx
  408656:	je     408759 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x189>
  40865c:	mov    r15,rcx
  40865f:	mov    r12,rsi
  408662:	mov    rax,QWORD PTR [rsi+0x10]
  408666:	xor    ebp,ebp
  408668:	jmp    408684 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xb4>
  40866a:	nop    WORD PTR [rax+rax*1+0x0]
  408670:	inc    rax
  408673:	mov    QWORD PTR [r12+0x10],rax
  408678:	inc    rbp
  40867b:	cmp    rbp,r14
  40867e:	je     408759 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x189>
  408684:	mov    rcx,QWORD PTR [r12+0x18]
  408689:	cmp    rax,rcx
  40868c:	jle    4086f5 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x125>
  40868e:	inc    QWORD PTR fs:0xffffffffffffff80
  408697:	mov    rax,QWORD PTR [r12]
  40869b:	mov    rcx,QWORD PTR [rax]
  40869e:	mov    QWORD PTR [r12+0x18],rcx
  4086a3:	mov    rax,QWORD PTR [r12+0x10]
  4086a8:	cmp    rax,rcx
  4086ab:	jle    4086ec <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x11c>
  4086ad:	inc    QWORD PTR fs:0xffffffffffffffc0
  4086b6:	mov    edx,DWORD PTR [r15+0x10]
  4086ba:	inc    edx
  4086bc:	mov    DWORD PTR [r15+0x10],edx
  4086c0:	test   edx,0x3ff
  4086c6:	jne    408689 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xb9>
  4086c8:	mov    rax,QWORD PTR [r15]
  4086cb:	movzx  eax,BYTE PTR [rax]
  4086ce:	cmp    al,0x1
  4086d0:	je     4087e8 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x218>
  4086d6:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4086db:	cmp    rax,QWORD PTR [r15+0x8]
  4086df:	jge    4087fe <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x22e>
  4086e5:	mov    rax,QWORD PTR [r12+0x10]
  4086ea:	jmp    408684 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xb4>
  4086ec:	inc    QWORD PTR fs:0xffffffffffffffa0
  4086f5:	mov    rdx,QWORD PTR [r12]
  4086f9:	mov    esi,eax
  4086fb:	and    esi,0x3fff
  408701:	shl    esi,0x7
  408704:	movdqa xmm0,XMMWORD PTR [rdx+rsi*1+0x80]
  40870d:	movdqa xmm1,XMMWORD PTR [rdx+rsi*1+0x90]
  408716:	paddq  xmm1,XMMWORD PTR [rdx+rsi*1+0xb0]
  40871f:	paddq  xmm0,XMMWORD PTR [rdx+rsi*1+0xa0]
  408728:	paddq  xmm0,xmm1
  40872c:	pshufd xmm1,xmm0,0xee
  408731:	paddq  xmm1,xmm0
  408735:	movq   rdx,xmm1
  40873a:	add    QWORD PTR [rbx+0x8],rdx
  40873e:	cmp    rax,rcx
  408741:	jne    408670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xa0>
  408747:	mov    rax,QWORD PTR [r12+0x8]
  40874c:	mov    QWORD PTR [rax],rcx
  40874f:	mov    rax,QWORD PTR [r12+0x10]
  408754:	jmp    408670 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xa0>
  408759:	lea    r15,[r13-0x80]
  408760:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  408765:	mov    QWORD PTR [rbx+0x20],rax
  408769:	call   400620 <sched_getcpu@plt>
  40876e:	cdqe
  408770:	shl    rax,0x8
  408774:	movups xmm0,XMMWORD PTR [r15]
  408778:	movups xmm1,XMMWORD PTR [r15+0x10]
  40877d:	movups xmm2,XMMWORD PTR [r15+0x20]
  408782:	movups xmm3,XMMWORD PTR [r15+0x30]
  408787:	movups XMMWORD PTR [rax+0x423500],xmm0
  40878e:	movups XMMWORD PTR [rax+0x423510],xmm1
  408795:	movups XMMWORD PTR [rax+0x423520],xmm2
  40879c:	movups XMMWORD PTR [rax+0x423530],xmm3
  4087a3:	movups xmm0,XMMWORD PTR [r15+0x40]
  4087a8:	movups XMMWORD PTR [rax+0x423540],xmm0
  4087af:	movups xmm0,XMMWORD PTR [r15+0x50]
  4087b4:	movups XMMWORD PTR [rax+0x423550],xmm0
  4087bb:	movups xmm0,XMMWORD PTR [r15+0x60]
  4087c0:	movups XMMWORD PTR [rax+0x423560],xmm0
  4087c7:	movups xmm0,XMMWORD PTR [r15+0x70]
  4087cc:	movups XMMWORD PTR [rax+0x423570],xmm0
  4087d3:	mov    QWORD PTR [rbx],r14
  4087d6:	mov    rax,rbx
  4087d9:	add    rsp,0x8
  4087dd:	pop    rbx
  4087de:	pop    r12
  4087e0:	pop    r13
  4087e2:	pop    r14
  4087e4:	pop    r15
  4087e6:	pop    rbp
  4087e7:	ret
  4087e8:	mov    edi,0x1
  4087ed:	call   400450 <__cxa_allocate_exception@plt>
  4087f2:	mov    r14,rax
  4087f5:	mov    esi,0x41c0a0
  4087fa:	xor    edx,edx
  4087fc:	jmp    408822 <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x252>
  4087fe:	mov    edi,0x10
  408803:	call   400450 <__cxa_allocate_exception@plt>
  408808:	mov    r14,rax
  40880b:	mov    esi,0x41bffb
  408810:	mov    rdi,rax
  408813:	call   400410 <_ZNSt13runtime_errorC1EPKc@plt>
  408818:	mov    edx,0x400550
  40881d:	mov    esi,0x422dc0
  408822:	mov    rdi,r14
  408825:	call   400710 <__cxa_throw@plt>
  40882a:	mov    r15,rax
  40882d:	mov    rdi,r14
  408830:	call   4004d0 <__cxa_free_exception@plt>
  408835:	jmp    40883a <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x26a>
  408837:	mov    r15,rax
  40883a:	cmp    QWORD PTR [rbx+0x28],0x0
  40883f:	je     40884d <_ZN15broadcast_bench7consumeILb0EN16DisruptorAdapter6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x27d>
  408841:	add    rbx,0x28
  408845:	mov    rdi,rbx
  408848:	call   4004f0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  40884d:	mov    rdi,r15
  408850:	call   400730 <_Unwind_Resume@plt>
