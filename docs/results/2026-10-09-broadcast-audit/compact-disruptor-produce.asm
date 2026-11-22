
/tmp/bring-broadcast-audit/compact:     file format elf64-x86-64


Disassembly of section .text:

0000000000406f70 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE>:
  406f70:	push   rbp
  406f71:	push   r15
  406f73:	push   r14
  406f75:	push   r13
  406f77:	push   r12
  406f79:	push   rbx
  406f7a:	push   rax
  406f7b:	mov    QWORD PTR [rsp],rsi
  406f7f:	test   rsi,rsi
  406f82:	je     407177 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x207>
  406f88:	mov    rbx,rdx
  406f8b:	mov    r15,rdi
  406f8e:	xor    r12d,r12d
  406f91:	jmp    40702a <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0xba>
  406f96:	cs nop WORD PTR [rax+rax*1+0x0]
  406fa0:	lea    rcx,[r12+0x1]
  406fa5:	lea    rdx,[r12+0x2]
  406faa:	lea    rsi,[r12+0x3]
  406faf:	lea    rdi,[r12+0x4]
  406fb4:	lea    r8,[r12+0x5]
  406fb9:	lea    r9,[r12+0x6]
  406fbe:	inc    r13
  406fc1:	mov    QWORD PTR [r14+0x60],r13
  406fc5:	mov    r10d,r13d
  406fc8:	and    r10d,0x3fff
  406fcf:	shl    r10d,0x6
  406fd3:	mov    QWORD PTR [rax+r10*1+0x80],r12
  406fdb:	add    r12,0x7
  406fdf:	mov    QWORD PTR [rax+r10*1+0x88],rcx
  406fe7:	mov    QWORD PTR [rax+r10*1+0x90],rdx
  406fef:	mov    QWORD PTR [rax+r10*1+0x98],rsi
  406ff7:	mov    QWORD PTR [rax+r10*1+0xa0],rdi
  406fff:	mov    QWORD PTR [rax+r10*1+0xa8],r8
  407007:	mov    QWORD PTR [rax+r10*1+0xb0],r9
  40700f:	mov    QWORD PTR [rax+r10*1+0xb8],r12
  407017:	mov    rax,QWORD PTR [r15]
  40701a:	mov    QWORD PTR [rax],r13
  40701d:	mov    r12,rcx
  407020:	cmp    rcx,QWORD PTR [rsp]
  407024:	je     407177 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x207>
  40702a:	mov    r14,QWORD PTR [r15]
  40702d:	mov    r13,QWORD PTR [r14+0x60]
  407031:	mov    rcx,QWORD PTR [r14+0x68]
  407035:	lea    rbp,[r13-0x3fff]
  40703c:	cmp    rbp,rcx
  40703f:	setle  al
  407042:	cmp    rcx,r13
  407045:	setle  dl
  407048:	test   al,dl
  40704a:	jne    407112 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  407050:	lea    rax,[r14+0x68]
  407054:	mov    rcx,QWORD PTR [r14+0x48]
  407058:	mov    rdx,QWORD PTR [r14+0x50]
  40705c:	cmp    rcx,rdx
  40705f:	jne    4070b0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x140>
  407061:	jmp    4070c6 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x156>
  407063:	data16 data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  407070:	mov    r14,QWORD PTR [r15]
  407073:	mov    r13,QWORD PTR [r14+0x60]
  407077:	mov    rcx,QWORD PTR [r14+0x68]
  40707b:	lea    rbp,[r13-0x3fff]
  407082:	lea    rax,[r14+0x68]
  407086:	cmp    rbp,rcx
  407089:	setg   dl
  40708c:	cmp    rcx,r13
  40708f:	setg   sil
  407093:	or     sil,dl
  407096:	je     407112 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  407098:	mov    rcx,QWORD PTR [r14+0x48]
  40709c:	mov    rdx,QWORD PTR [r14+0x50]
  4070a0:	cmp    rcx,rdx
  4070a3:	je     4070c6 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x156>
  4070a5:	data16 cs nop WORD PTR [rax+rax*1+0x0]
  4070b0:	mov    rsi,QWORD PTR [rcx]
  4070b3:	mov    rsi,QWORD PTR [rsi]
  4070b6:	cmp    rsi,r13
  4070b9:	cmovl  r13,rsi
  4070bd:	add    rcx,0x8
  4070c1:	cmp    rcx,rdx
  4070c4:	jne    4070b0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x140>
  4070c6:	mov    QWORD PTR [rax],r13
  4070c9:	cmp    rbp,r13
  4070cc:	jle    407100 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x190>
  4070ce:	mov    eax,DWORD PTR [rbx+0x10]
  4070d1:	inc    eax
  4070d3:	mov    DWORD PTR [rbx+0x10],eax
  4070d6:	test   eax,0x3ff
  4070db:	jne    407070 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x100>
  4070dd:	mov    rax,QWORD PTR [rbx]
  4070e0:	movzx  eax,BYTE PTR [rax]
  4070e3:	cmp    al,0x1
  4070e5:	je     407188 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x218>
  4070eb:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  4070f0:	cmp    rax,QWORD PTR [rbx+0x8]
  4070f4:	jl     407070 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x100>
  4070fa:	jmp    4071a1 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x231>
  4070ff:	nop
  407100:	mov    r14,QWORD PTR [r15]
  407103:	mov    r13,QWORD PTR [r14+0x60]
  407107:	mov    rcx,QWORD PTR [r14+0x68]
  40710b:	lea    rbp,[r13-0x3fff]
  407112:	cmp    rbp,rcx
  407115:	jg     407135 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  407117:	mov    rax,r14
  40711a:	cmp    rcx,r13
  40711d:	jle    406fa0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  407123:	jmp    407135 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  407125:	data16 cs nop WORD PTR [rax+rax*1+0x0]
  407130:	call   400630 <sched_yield@plt>
  407135:	mov    rcx,QWORD PTR [r14+0x48]
  407139:	mov    rdx,QWORD PTR [r14+0x50]
  40713d:	mov    rax,r13
  407140:	cmp    rcx,rdx
  407143:	je     407166 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1f6>
  407145:	mov    rax,r13
  407148:	nop    DWORD PTR [rax+rax*1+0x0]
  407150:	mov    rsi,QWORD PTR [rcx]
  407153:	mov    rsi,QWORD PTR [rsi]
  407156:	cmp    rsi,rax
  407159:	cmovl  rax,rsi
  40715d:	add    rcx,0x8
  407161:	cmp    rcx,rdx
  407164:	jne    407150 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1e0>
  407166:	cmp    rbp,rax
  407169:	jg     407130 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c0>
  40716b:	mov    QWORD PTR [r14+0x68],rax
  40716f:	mov    rax,QWORD PTR [r15]
  407172:	jmp    406fa0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  407177:	xor    eax,eax
  407179:	add    rsp,0x8
  40717d:	pop    rbx
  40717e:	pop    r12
  407180:	pop    r13
  407182:	pop    r14
  407184:	pop    r15
  407186:	pop    rbp
  407187:	ret
  407188:	mov    edi,0x1
  40718d:	call   400420 <__cxa_allocate_exception@plt>
  407192:	mov    esi,0x419fc0
  407197:	mov    rdi,rax
  40719a:	xor    edx,edx
  40719c:	call   4006d0 <__cxa_throw@plt>
  4071a1:	mov    edi,0x10
  4071a6:	call   400420 <__cxa_allocate_exception@plt>
  4071ab:	mov    rbx,rax
  4071ae:	mov    esi,0x419f1f
  4071b3:	mov    rdi,rax
  4071b6:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  4071bb:	mov    esi,0x420dc0
  4071c0:	mov    edx,0x400520
  4071c5:	mov    rdi,rbx
  4071c8:	call   4006d0 <__cxa_throw@plt>
  4071cd:	mov    r14,rax
  4071d0:	mov    rdi,rbx
  4071d3:	call   4004a0 <__cxa_free_exception@plt>
  4071d8:	mov    rdi,r14
  4071db:	call   4006f0 <_Unwind_Resume@plt>
