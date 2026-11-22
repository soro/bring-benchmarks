
/tmp/bring-broadcast-audit/scalar-compact:     file format elf64-x86-64


Disassembly of section .text:

0000000000406ed0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE>:
  406ed0:	push   rbp
  406ed1:	push   r15
  406ed3:	push   r14
  406ed5:	push   r13
  406ed7:	push   r12
  406ed9:	push   rbx
  406eda:	push   rax
  406edb:	mov    QWORD PTR [rsp],rsi
  406edf:	test   rsi,rsi
  406ee2:	je     4070d7 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x207>
  406ee8:	mov    rbx,rdx
  406eeb:	mov    r15,rdi
  406eee:	xor    r12d,r12d
  406ef1:	jmp    406f8a <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0xba>
  406ef6:	cs nop WORD PTR [rax+rax*1+0x0]
  406f00:	lea    rcx,[r12+0x1]
  406f05:	lea    rdx,[r12+0x2]
  406f0a:	lea    rsi,[r12+0x3]
  406f0f:	lea    rdi,[r12+0x4]
  406f14:	lea    r8,[r12+0x5]
  406f19:	lea    r9,[r12+0x6]
  406f1e:	inc    r13
  406f21:	mov    QWORD PTR [r14+0x60],r13
  406f25:	mov    r10d,r13d
  406f28:	and    r10d,0x3fff
  406f2f:	shl    r10d,0x6
  406f33:	mov    QWORD PTR [rax+r10*1+0x80],r12
  406f3b:	add    r12,0x7
  406f3f:	mov    QWORD PTR [rax+r10*1+0x88],rcx
  406f47:	mov    QWORD PTR [rax+r10*1+0x90],rdx
  406f4f:	mov    QWORD PTR [rax+r10*1+0x98],rsi
  406f57:	mov    QWORD PTR [rax+r10*1+0xa0],rdi
  406f5f:	mov    QWORD PTR [rax+r10*1+0xa8],r8
  406f67:	mov    QWORD PTR [rax+r10*1+0xb0],r9
  406f6f:	mov    QWORD PTR [rax+r10*1+0xb8],r12
  406f77:	mov    rax,QWORD PTR [r15]
  406f7a:	mov    QWORD PTR [rax],r13
  406f7d:	mov    r12,rcx
  406f80:	cmp    rcx,QWORD PTR [rsp]
  406f84:	je     4070d7 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x207>
  406f8a:	mov    r14,QWORD PTR [r15]
  406f8d:	mov    r13,QWORD PTR [r14+0x60]
  406f91:	mov    rcx,QWORD PTR [r14+0x68]
  406f95:	lea    rbp,[r13-0x3fff]
  406f9c:	cmp    rbp,rcx
  406f9f:	setle  al
  406fa2:	cmp    rcx,r13
  406fa5:	setle  dl
  406fa8:	test   al,dl
  406faa:	jne    407072 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  406fb0:	lea    rax,[r14+0x68]
  406fb4:	mov    rcx,QWORD PTR [r14+0x48]
  406fb8:	mov    rdx,QWORD PTR [r14+0x50]
  406fbc:	cmp    rcx,rdx
  406fbf:	jne    407010 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x140>
  406fc1:	jmp    407026 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x156>
  406fc3:	data16 data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  406fd0:	mov    r14,QWORD PTR [r15]
  406fd3:	mov    r13,QWORD PTR [r14+0x60]
  406fd7:	mov    rcx,QWORD PTR [r14+0x68]
  406fdb:	lea    rbp,[r13-0x3fff]
  406fe2:	lea    rax,[r14+0x68]
  406fe6:	cmp    rbp,rcx
  406fe9:	setg   dl
  406fec:	cmp    rcx,r13
  406fef:	setg   sil
  406ff3:	or     sil,dl
  406ff6:	je     407072 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  406ff8:	mov    rcx,QWORD PTR [r14+0x48]
  406ffc:	mov    rdx,QWORD PTR [r14+0x50]
  407000:	cmp    rcx,rdx
  407003:	je     407026 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x156>
  407005:	data16 cs nop WORD PTR [rax+rax*1+0x0]
  407010:	mov    rsi,QWORD PTR [rcx]
  407013:	mov    rsi,QWORD PTR [rsi]
  407016:	cmp    rsi,r13
  407019:	cmovl  r13,rsi
  40701d:	add    rcx,0x8
  407021:	cmp    rcx,rdx
  407024:	jne    407010 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x140>
  407026:	mov    QWORD PTR [rax],r13
  407029:	cmp    rbp,r13
  40702c:	jle    407060 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x190>
  40702e:	mov    eax,DWORD PTR [rbx+0x10]
  407031:	inc    eax
  407033:	mov    DWORD PTR [rbx+0x10],eax
  407036:	test   eax,0x3ff
  40703b:	jne    406fd0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x100>
  40703d:	mov    rax,QWORD PTR [rbx]
  407040:	movzx  eax,BYTE PTR [rax]
  407043:	cmp    al,0x1
  407045:	je     4070e8 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x218>
  40704b:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  407050:	cmp    rax,QWORD PTR [rbx+0x8]
  407054:	jl     406fd0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x100>
  40705a:	jmp    407101 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x231>
  40705f:	nop
  407060:	mov    r14,QWORD PTR [r15]
  407063:	mov    r13,QWORD PTR [r14+0x60]
  407067:	mov    rcx,QWORD PTR [r14+0x68]
  40706b:	lea    rbp,[r13-0x3fff]
  407072:	cmp    rbp,rcx
  407075:	jg     407095 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  407077:	mov    rax,r14
  40707a:	cmp    rcx,r13
  40707d:	jle    406f00 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  407083:	jmp    407095 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  407085:	data16 cs nop WORD PTR [rax+rax*1+0x0]
  407090:	call   400630 <sched_yield@plt>
  407095:	mov    rcx,QWORD PTR [r14+0x48]
  407099:	mov    rdx,QWORD PTR [r14+0x50]
  40709d:	mov    rax,r13
  4070a0:	cmp    rcx,rdx
  4070a3:	je     4070c6 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1f6>
  4070a5:	mov    rax,r13
  4070a8:	nop    DWORD PTR [rax+rax*1+0x0]
  4070b0:	mov    rsi,QWORD PTR [rcx]
  4070b3:	mov    rsi,QWORD PTR [rsi]
  4070b6:	cmp    rsi,rax
  4070b9:	cmovl  rax,rsi
  4070bd:	add    rcx,0x8
  4070c1:	cmp    rcx,rdx
  4070c4:	jne    4070b0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1e0>
  4070c6:	cmp    rbp,rax
  4070c9:	jg     407090 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c0>
  4070cb:	mov    QWORD PTR [r14+0x68],rax
  4070cf:	mov    rax,QWORD PTR [r15]
  4070d2:	jmp    406f00 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  4070d7:	xor    eax,eax
  4070d9:	add    rsp,0x8
  4070dd:	pop    rbx
  4070de:	pop    r12
  4070e0:	pop    r13
  4070e2:	pop    r14
  4070e4:	pop    r15
  4070e6:	pop    rbp
  4070e7:	ret
  4070e8:	mov    edi,0x1
  4070ed:	call   400420 <__cxa_allocate_exception@plt>
  4070f2:	mov    esi,0x419fc0
  4070f7:	mov    rdi,rax
  4070fa:	xor    edx,edx
  4070fc:	call   4006d0 <__cxa_throw@plt>
  407101:	mov    edi,0x10
  407106:	call   400420 <__cxa_allocate_exception@plt>
  40710b:	mov    rbx,rax
  40710e:	mov    esi,0x419f1f
  407113:	mov    rdi,rax
  407116:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40711b:	mov    esi,0x420dc0
  407120:	mov    edx,0x400520
  407125:	mov    rdi,rbx
  407128:	call   4006d0 <__cxa_throw@plt>
  40712d:	mov    r14,rax
  407130:	mov    rdi,rbx
  407133:	call   4004a0 <__cxa_free_exception@plt>
  407138:	mov    rdi,r14
  40713b:	call   4006f0 <_Unwind_Resume@plt>
