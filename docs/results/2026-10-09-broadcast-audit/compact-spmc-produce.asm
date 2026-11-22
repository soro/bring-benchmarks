
/tmp/bring-broadcast-audit/compact:     file format elf64-x86-64


Disassembly of section .text:

000000000040a170 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE>:
  40a170:	push   rbp
  40a171:	push   r15
  40a173:	push   r14
  40a175:	push   r13
  40a177:	push   r12
  40a179:	push   rbx
  40a17a:	push   rax
  40a17b:	test   rsi,rsi
  40a17e:	je     40a2b6 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x146>
  40a184:	xor    r14d,r14d
  40a187:	movabs rbx,0x8000000000000000
  40a191:	jmp    40a1ac <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a193:	data16 data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  40a1a0:	mov    r14,rcx
  40a1a3:	cmp    rcx,rsi
  40a1a6:	je     40a2b6 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x146>
  40a1ac:	mov    rax,QWORD PTR [rdi+0x18]
  40a1b0:	cmp    rax,QWORD PTR [rdi+0x20]
  40a1b4:	je     40a220 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0xb0>
  40a1b6:	lea    rcx,[r14+0x1]
  40a1ba:	lea    r9,[r14+0x2]
  40a1be:	lea    r10,[r14+0x3]
  40a1c2:	lea    r11,[r14+0x4]
  40a1c6:	lea    r15,[r14+0x5]
  40a1ca:	lea    r12,[r14+0x6]
  40a1ce:	mov    r8,QWORD PTR [rdi]
  40a1d1:	mov    r13,QWORD PTR [rdi+0x10]
  40a1d5:	mov    ebp,eax
  40a1d7:	and    ebp,0x3fff
  40a1dd:	shl    ebp,0x6
  40a1e0:	mov    QWORD PTR [r13+rbp*1+0x0],r14
  40a1e5:	add    r14,0x7
  40a1e9:	mov    QWORD PTR [r13+rbp*1+0x8],rcx
  40a1ee:	mov    QWORD PTR [r13+rbp*1+0x10],r9
  40a1f3:	mov    QWORD PTR [r13+rbp*1+0x18],r10
  40a1f8:	mov    QWORD PTR [r13+rbp*1+0x20],r11
  40a1fd:	mov    QWORD PTR [r13+rbp*1+0x28],r15
  40a202:	mov    QWORD PTR [r13+rbp*1+0x30],r12
  40a207:	mov    QWORD PTR [r13+rbp*1+0x38],r14
  40a20c:	inc    rax
  40a20f:	mov    QWORD PTR [rdi+0x18],rax
  40a213:	mov    QWORD PTR [r8],rax
  40a216:	test   al,0x7
  40a218:	jne    40a1a0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x30>
  40a21a:	mov    QWORD PTR [r8+0x40],rax
  40a21e:	jmp    40a1a0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x30>
  40a220:	mov    rcx,QWORD PTR [rdi]
  40a223:	shr    eax,0xd
  40a226:	and    eax,0x1
  40a229:	mov    r8d,eax
  40a22c:	shl    r8d,0x6
  40a230:	mov    r9,QWORD PTR [rcx+r8*1+0x80]
  40a238:	neg    r9
  40a23b:	jo     40a27d <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x10d>
  40a23d:	mov    eax,DWORD PTR [rdx+0x10]
  40a240:	inc    eax
  40a242:	mov    DWORD PTR [rdx+0x10],eax
  40a245:	test   eax,0x3ff
  40a24a:	jne    40a1ac <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a250:	mov    rax,QWORD PTR [rdx]
  40a253:	movzx  eax,BYTE PTR [rax]
  40a256:	cmp    al,0x1
  40a258:	je     40a2c7 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x157>
  40a25a:	mov    r12,rdi
  40a25d:	mov    r15,rsi
  40a260:	mov    r13,rdx
  40a263:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40a268:	mov    rdx,r13
  40a26b:	cmp    rax,QWORD PTR [r13+0x8]
  40a26f:	mov    rsi,r15
  40a272:	mov    rdi,r12
  40a275:	jl     40a1ac <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a27b:	jmp    40a2e0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x170>
  40a27d:	add    r8,rcx
  40a280:	add    r8,0x80
  40a287:	sub    rcx,0xffffffffffffff80
  40a28b:	xor    eax,0x1
  40a28e:	shl    eax,0x6
  40a291:	lock or QWORD PTR [rcx+rax*1],rbx
  40a296:	mov    rax,QWORD PTR [rdi+0x18]
  40a29a:	mov    QWORD PTR [r8+0x8],rax
  40a29e:	mov    QWORD PTR [r8],0x0
  40a2a5:	add    QWORD PTR [rdi+0x20],0x2000
  40a2ad:	mov    rax,QWORD PTR [rdi+0x18]
  40a2b1:	jmp    40a1b6 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x46>
  40a2b6:	xor    eax,eax
  40a2b8:	add    rsp,0x8
  40a2bc:	pop    rbx
  40a2bd:	pop    r12
  40a2bf:	pop    r13
  40a2c1:	pop    r14
  40a2c3:	pop    r15
  40a2c5:	pop    rbp
  40a2c6:	ret
  40a2c7:	mov    edi,0x1
  40a2cc:	call   400420 <__cxa_allocate_exception@plt>
  40a2d1:	mov    esi,0x419fc0
  40a2d6:	mov    rdi,rax
  40a2d9:	xor    edx,edx
  40a2db:	call   4006d0 <__cxa_throw@plt>
  40a2e0:	mov    edi,0x10
  40a2e5:	call   400420 <__cxa_allocate_exception@plt>
  40a2ea:	mov    rbx,rax
  40a2ed:	mov    esi,0x419f1f
  40a2f2:	mov    rdi,rax
  40a2f5:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40a2fa:	mov    esi,0x420dc0
  40a2ff:	mov    edx,0x400520
  40a304:	mov    rdi,rbx
  40a307:	call   4006d0 <__cxa_throw@plt>
  40a30c:	mov    r14,rax
  40a30f:	mov    rdi,rbx
  40a312:	call   4004a0 <__cxa_free_exception@plt>
  40a317:	mov    rdi,r14
  40a31a:	call   4006f0 <_Unwind_Resume@plt>
