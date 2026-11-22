
/tmp/bring-broadcast-audit/scalar-compact:     file format elf64-x86-64


Disassembly of section .text:

000000000040a140 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE>:
  40a140:	push   rbp
  40a141:	push   r15
  40a143:	push   r14
  40a145:	push   r13
  40a147:	push   r12
  40a149:	push   rbx
  40a14a:	push   rax
  40a14b:	test   rsi,rsi
  40a14e:	je     40a286 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x146>
  40a154:	xor    r14d,r14d
  40a157:	movabs rbx,0x8000000000000000
  40a161:	jmp    40a17c <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a163:	data16 data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  40a170:	mov    r14,rcx
  40a173:	cmp    rcx,rsi
  40a176:	je     40a286 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x146>
  40a17c:	mov    rax,QWORD PTR [rdi+0x18]
  40a180:	cmp    rax,QWORD PTR [rdi+0x20]
  40a184:	je     40a1f0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0xb0>
  40a186:	lea    rcx,[r14+0x1]
  40a18a:	lea    r9,[r14+0x2]
  40a18e:	lea    r10,[r14+0x3]
  40a192:	lea    r11,[r14+0x4]
  40a196:	lea    r15,[r14+0x5]
  40a19a:	lea    r12,[r14+0x6]
  40a19e:	mov    r8,QWORD PTR [rdi]
  40a1a1:	mov    r13,QWORD PTR [rdi+0x10]
  40a1a5:	mov    ebp,eax
  40a1a7:	and    ebp,0x3fff
  40a1ad:	shl    ebp,0x6
  40a1b0:	mov    QWORD PTR [r13+rbp*1+0x0],r14
  40a1b5:	add    r14,0x7
  40a1b9:	mov    QWORD PTR [r13+rbp*1+0x8],rcx
  40a1be:	mov    QWORD PTR [r13+rbp*1+0x10],r9
  40a1c3:	mov    QWORD PTR [r13+rbp*1+0x18],r10
  40a1c8:	mov    QWORD PTR [r13+rbp*1+0x20],r11
  40a1cd:	mov    QWORD PTR [r13+rbp*1+0x28],r15
  40a1d2:	mov    QWORD PTR [r13+rbp*1+0x30],r12
  40a1d7:	mov    QWORD PTR [r13+rbp*1+0x38],r14
  40a1dc:	inc    rax
  40a1df:	mov    QWORD PTR [rdi+0x18],rax
  40a1e3:	mov    QWORD PTR [r8],rax
  40a1e6:	test   al,0x7
  40a1e8:	jne    40a170 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x30>
  40a1ea:	mov    QWORD PTR [r8+0x40],rax
  40a1ee:	jmp    40a170 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x30>
  40a1f0:	mov    rcx,QWORD PTR [rdi]
  40a1f3:	shr    eax,0xd
  40a1f6:	and    eax,0x1
  40a1f9:	mov    r8d,eax
  40a1fc:	shl    r8d,0x6
  40a200:	mov    r9,QWORD PTR [rcx+r8*1+0x80]
  40a208:	neg    r9
  40a20b:	jo     40a24d <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x10d>
  40a20d:	mov    eax,DWORD PTR [rdx+0x10]
  40a210:	inc    eax
  40a212:	mov    DWORD PTR [rdx+0x10],eax
  40a215:	test   eax,0x3ff
  40a21a:	jne    40a17c <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a220:	mov    rax,QWORD PTR [rdx]
  40a223:	movzx  eax,BYTE PTR [rax]
  40a226:	cmp    al,0x1
  40a228:	je     40a297 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x157>
  40a22a:	mov    r12,rdi
  40a22d:	mov    r15,rsi
  40a230:	mov    r13,rdx
  40a233:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40a238:	mov    rdx,r13
  40a23b:	cmp    rax,QWORD PTR [r13+0x8]
  40a23f:	mov    rsi,r15
  40a242:	mov    rdi,r12
  40a245:	jl     40a17c <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x3c>
  40a24b:	jmp    40a2b0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x170>
  40a24d:	add    r8,rcx
  40a250:	add    r8,0x80
  40a257:	sub    rcx,0xffffffffffffff80
  40a25b:	xor    eax,0x1
  40a25e:	shl    eax,0x6
  40a261:	lock or QWORD PTR [rcx+rax*1],rbx
  40a266:	mov    rax,QWORD PTR [rdi+0x18]
  40a26a:	mov    QWORD PTR [r8+0x8],rax
  40a26e:	mov    QWORD PTR [r8],0x0
  40a275:	add    QWORD PTR [rdi+0x20],0x2000
  40a27d:	mov    rax,QWORD PTR [rdi+0x18]
  40a281:	jmp    40a186 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x46>
  40a286:	xor    eax,eax
  40a288:	add    rsp,0x8
  40a28c:	pop    rbx
  40a28d:	pop    r12
  40a28f:	pop    r13
  40a291:	pop    r14
  40a293:	pop    r15
  40a295:	pop    rbp
  40a296:	ret
  40a297:	mov    edi,0x1
  40a29c:	call   400420 <__cxa_allocate_exception@plt>
  40a2a1:	mov    esi,0x419fc0
  40a2a6:	mov    rdi,rax
  40a2a9:	xor    edx,edx
  40a2ab:	call   4006d0 <__cxa_throw@plt>
  40a2b0:	mov    edi,0x10
  40a2b5:	call   400420 <__cxa_allocate_exception@plt>
  40a2ba:	mov    rbx,rax
  40a2bd:	mov    esi,0x419f1f
  40a2c2:	mov    rdi,rax
  40a2c5:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40a2ca:	mov    esi,0x420dc0
  40a2cf:	mov    edx,0x400520
  40a2d4:	mov    rdi,rbx
  40a2d7:	call   4006d0 <__cxa_throw@plt>
  40a2dc:	mov    r14,rax
  40a2df:	mov    rdi,rbx
  40a2e2:	call   4004a0 <__cxa_free_exception@plt>
  40a2e7:	mov    rdi,r14
  40a2ea:	call   4006f0 <_Unwind_Resume@plt>
