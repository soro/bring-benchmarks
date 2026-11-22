
/tmp/bring-broadcast-audit/light-native:     file format elf64-x86-64


Disassembly of section .text:

000000000040b2f0 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE>:
  40b2f0:	push   rbp
  40b2f1:	push   r15
  40b2f3:	push   r14
  40b2f5:	push   r13
  40b2f7:	push   r12
  40b2f9:	push   rbx
  40b2fa:	push   rax
  40b2fb:	test   rsi,rsi
  40b2fe:	je     40b314 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x24>
  40b300:	xor    r14d,r14d
  40b303:	xor    eax,eax
  40b305:	mov    r9,QWORD PTR [rdi+0x18]
  40b309:	cmp    r9,QWORD PTR [rdi+0x20]
  40b30d:	jne    40b360 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x70>
  40b30f:	jmp    40b3e5 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0xf5>
  40b314:	xor    eax,eax
  40b316:	jmp    40b470 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x180>
  40b31b:	lea    r10,[r8+rcx*1]
  40b31f:	add    r10,0x80
  40b326:	sub    r8,0xffffffffffffff80
  40b32a:	xor    r9d,0x1
  40b32e:	shl    r9d,0x6
  40b332:	movabs rcx,0x8000000000000000
  40b33c:	lock or QWORD PTR [r8+r9*1],rcx
  40b341:	mov    rcx,QWORD PTR [rdi+0x18]
  40b345:	mov    QWORD PTR [r10+0x8],rcx
  40b349:	mov    QWORD PTR [r10],0x0
  40b350:	add    QWORD PTR [rdi+0x20],0x2000
  40b358:	mov    r9,QWORD PTR [rdi+0x18]
  40b35c:	nop    DWORD PTR [rax+0x0]
  40b360:	lea    r8,[r14+0x1]
  40b364:	lea    r10,[r14+0x2]
  40b368:	lea    r11,[r14+0x3]
  40b36c:	lea    r15,[r14+0x4]
  40b370:	lea    r12,[r14+0x5]
  40b374:	lea    r13,[r14+0x6]
  40b378:	mov    rbx,QWORD PTR [rdi]
  40b37b:	mov    rbp,QWORD PTR [rdi+0x10]
  40b37f:	mov    ecx,r9d
  40b382:	and    ecx,0x3fff
  40b388:	shl    ecx,0x6
  40b38b:	mov    QWORD PTR [rbp+rcx*1+0x0],r14
  40b390:	add    r14,0x7
  40b394:	mov    QWORD PTR [rbp+rcx*1+0x8],r8
  40b399:	mov    QWORD PTR [rbp+rcx*1+0x10],r10
  40b39e:	mov    QWORD PTR [rbp+rcx*1+0x18],r11
  40b3a3:	mov    QWORD PTR [rbp+rcx*1+0x20],r15
  40b3a8:	mov    QWORD PTR [rbp+rcx*1+0x28],r12
  40b3ad:	mov    QWORD PTR [rbp+rcx*1+0x30],r13
  40b3b2:	mov    QWORD PTR [rbp+rcx*1+0x38],r14
  40b3b7:	inc    r9
  40b3ba:	mov    QWORD PTR [rdi+0x18],r9
  40b3be:	mov    QWORD PTR [rbx],r9
  40b3c1:	test   r9b,0x7
  40b3c5:	je     40b460 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x170>
  40b3cb:	mov    r14,r8
  40b3ce:	cmp    r8,rsi
  40b3d1:	je     40b470 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x180>
  40b3d7:	mov    r9,QWORD PTR [rdi+0x18]
  40b3db:	cmp    r9,QWORD PTR [rdi+0x20]
  40b3df:	jne    40b360 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x70>
  40b3e5:	mov    r8,QWORD PTR [rdi]
  40b3e8:	shr    r9d,0xd
  40b3ec:	and    r9d,0x1
  40b3f0:	mov    ecx,r9d
  40b3f3:	shl    ecx,0x6
  40b3f6:	mov    r10,QWORD PTR [r8+rcx*1+0x80]
  40b3fe:	neg    r10
  40b401:	jo     40b31b <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x2b>
  40b407:	mov    ecx,DWORD PTR [rdx+0x10]
  40b40a:	inc    ecx
  40b40c:	mov    DWORD PTR [rdx+0x10],ecx
  40b40f:	test   ecx,0x3ff
  40b415:	jne    40b444 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x154>
  40b417:	mov    r15,rax
  40b41a:	mov    rax,QWORD PTR [rdx]
  40b41d:	movzx  eax,BYTE PTR [rax]
  40b420:	cmp    al,0x1
  40b422:	je     40b47f <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x18f>
  40b424:	mov    r13,rdi
  40b427:	mov    r12,rsi
  40b42a:	mov    rbp,rdx
  40b42d:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40b432:	mov    rdx,rbp
  40b435:	cmp    rax,QWORD PTR [rbp+0x8]
  40b439:	mov    rsi,r12
  40b43c:	mov    rdi,r13
  40b43f:	mov    rax,r15
  40b442:	jge    40b498 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x1a8>
  40b444:	mov    r9,QWORD PTR [rdi+0x18]
  40b448:	inc    rax
  40b44b:	cmp    r9,QWORD PTR [rdi+0x20]
  40b44f:	jne    40b360 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0x70>
  40b455:	jmp    40b3e5 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0xf5>
  40b457:	nop    WORD PTR [rax+rax*1+0x0]
  40b460:	mov    QWORD PTR [rbx+0x40],r9
  40b464:	mov    r14,r8
  40b467:	cmp    r8,rsi
  40b46a:	jne    40b3d7 <_ZN15broadcast_bench7produceILb0ENS_11SpmcAdapterIN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmEEEEEEmRT0_mRNS_13RetryWatchdogE+0xe7>
  40b470:	add    rsp,0x8
  40b474:	pop    rbx
  40b475:	pop    r12
  40b477:	pop    r13
  40b479:	pop    r14
  40b47b:	pop    r15
  40b47d:	pop    rbp
  40b47e:	ret
  40b47f:	mov    edi,0x1
  40b484:	call   400450 <__cxa_allocate_exception@plt>
  40b489:	mov    esi,0x41c0a0
  40b48e:	mov    rdi,rax
  40b491:	xor    edx,edx
  40b493:	call   400710 <__cxa_throw@plt>
  40b498:	mov    edi,0x10
  40b49d:	call   400450 <__cxa_allocate_exception@plt>
  40b4a2:	mov    rbx,rax
  40b4a5:	mov    esi,0x41bffb
  40b4aa:	mov    rdi,rax
  40b4ad:	call   400410 <_ZNSt13runtime_errorC1EPKc@plt>
  40b4b2:	mov    esi,0x422dc0
  40b4b7:	mov    edx,0x400550
  40b4bc:	mov    rdi,rbx
  40b4bf:	call   400710 <__cxa_throw@plt>
  40b4c4:	mov    r14,rax
  40b4c7:	mov    rdi,rbx
  40b4ca:	call   4004d0 <__cxa_free_exception@plt>
  40b4cf:	mov    rdi,r14
  40b4d2:	call   400730 <_Unwind_Resume@plt>
