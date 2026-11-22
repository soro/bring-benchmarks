
/tmp/bring-broadcast-audit/light-native:     file format elf64-x86-64


Disassembly of section .text:

0000000000407f00 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE>:
  407f00:	push   rbp
  407f01:	push   r15
  407f03:	push   r14
  407f05:	push   r13
  407f07:	push   r12
  407f09:	push   rbx
  407f0a:	sub    rsp,0x18
  407f0e:	mov    QWORD PTR [rsp+0x10],rsi
  407f13:	test   rsi,rsi
  407f16:	je     40810c <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x20c>
  407f1c:	mov    rbx,rdx
  407f1f:	xor    r13d,r13d
  407f22:	xor    r12d,r12d
  407f25:	mov    QWORD PTR [rsp+0x8],rdi
  407f2a:	jmp    407fb5 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0xb5>
  407f2f:	nop
  407f30:	lea    rcx,[r13+0x1]
  407f34:	lea    rdx,[r13+0x2]
  407f38:	lea    rsi,[r13+0x3]
  407f3c:	lea    r11,[r13+0x4]
  407f40:	lea    r8,[r13+0x5]
  407f44:	lea    r9,[r13+0x6]
  407f48:	inc    rbp
  407f4b:	mov    QWORD PTR [r15+0x60],rbp
  407f4f:	mov    r10d,ebp
  407f52:	and    r10d,0x3fff
  407f59:	shl    r10d,0x7
  407f5d:	mov    QWORD PTR [rax+r10*1+0x80],r13
  407f65:	add    r13,0x7
  407f69:	mov    QWORD PTR [rax+r10*1+0x88],rcx
  407f71:	mov    QWORD PTR [rax+r10*1+0x90],rdx
  407f79:	mov    QWORD PTR [rax+r10*1+0x98],rsi
  407f81:	mov    QWORD PTR [rax+r10*1+0xa0],r11
  407f89:	mov    QWORD PTR [rax+r10*1+0xa8],r8
  407f91:	mov    QWORD PTR [rax+r10*1+0xb0],r9
  407f99:	mov    QWORD PTR [rax+r10*1+0xb8],r13
  407fa1:	mov    rax,QWORD PTR [rdi]
  407fa4:	mov    QWORD PTR [rax],rbp
  407fa7:	mov    r13,rcx
  407faa:	cmp    rcx,QWORD PTR [rsp+0x10]
  407faf:	je     40810f <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x20f>
  407fb5:	mov    r15,QWORD PTR [rdi]
  407fb8:	mov    rbp,QWORD PTR [r15+0x60]
  407fbc:	mov    rcx,QWORD PTR [r15+0x68]
  407fc0:	lea    r14,[rbp-0x3fff]
  407fc7:	cmp    r14,rcx
  407fca:	setle  al
  407fcd:	cmp    rcx,rbp
  407fd0:	setle  dl
  407fd3:	test   al,dl
  407fd5:	jne    4080a2 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  407fdb:	lea    rax,[r15+0x68]
  407fdf:	mov    rcx,QWORD PTR [r15+0x48]
  407fe3:	mov    rdx,QWORD PTR [r15+0x50]
  407fe7:	cmp    rcx,rdx
  407fea:	jne    408030 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x130>
  407fec:	jmp    408046 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x146>
  407fee:	xchg   ax,ax
  407ff0:	inc    r12
  407ff3:	mov    r15,QWORD PTR [rdi]
  407ff6:	mov    rbp,QWORD PTR [r15+0x60]
  407ffa:	mov    rcx,QWORD PTR [r15+0x68]
  407ffe:	lea    r14,[rbp-0x3fff]
  408005:	lea    rax,[r15+0x68]
  408009:	cmp    r14,rcx
  40800c:	setg   dl
  40800f:	cmp    rcx,rbp
  408012:	setg   sil
  408016:	or     sil,dl
  408019:	je     4080a2 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1a2>
  40801f:	mov    rcx,QWORD PTR [r15+0x48]
  408023:	mov    rdx,QWORD PTR [r15+0x50]
  408027:	cmp    rcx,rdx
  40802a:	je     408046 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x146>
  40802c:	nop    DWORD PTR [rax+0x0]
  408030:	mov    rsi,QWORD PTR [rcx]
  408033:	mov    rsi,QWORD PTR [rsi]
  408036:	cmp    rsi,rbp
  408039:	cmovl  rbp,rsi
  40803d:	add    rcx,0x8
  408041:	cmp    rcx,rdx
  408044:	jne    408030 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x130>
  408046:	mov    QWORD PTR [rax],rbp
  408049:	cmp    r14,rbp
  40804c:	jle    408090 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x190>
  40804e:	mov    eax,DWORD PTR [rbx+0x10]
  408051:	inc    eax
  408053:	mov    DWORD PTR [rbx+0x10],eax
  408056:	test   eax,0x3ff
  40805b:	jne    407ff0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0xf0>
  40805d:	mov    rax,QWORD PTR [rbx]
  408060:	movzx  eax,BYTE PTR [rax]
  408063:	cmp    al,0x1
  408065:	je     408121 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x221>
  40806b:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  408070:	cmp    rax,QWORD PTR [rbx+0x8]
  408074:	mov    rdi,QWORD PTR [rsp+0x8]
  408079:	jl     407ff0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0xf0>
  40807f:	jmp    40813a <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x23a>
  408084:	data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  408090:	mov    r15,QWORD PTR [rdi]
  408093:	mov    rbp,QWORD PTR [r15+0x60]
  408097:	mov    rcx,QWORD PTR [r15+0x68]
  40809b:	lea    r14,[rbp-0x3fff]
  4080a2:	cmp    r14,rcx
  4080a5:	jg     4080c5 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  4080a7:	mov    rax,r15
  4080aa:	cmp    rcx,rbp
  4080ad:	jle    407f30 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  4080b3:	jmp    4080c5 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c5>
  4080b5:	data16 cs nop WORD PTR [rax+rax*1+0x0]
  4080c0:	call   400670 <sched_yield@plt>
  4080c5:	mov    rcx,QWORD PTR [r15+0x48]
  4080c9:	mov    rdx,QWORD PTR [r15+0x50]
  4080cd:	mov    rax,rbp
  4080d0:	cmp    rcx,rdx
  4080d3:	je     4080f6 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1f6>
  4080d5:	mov    rax,rbp
  4080d8:	nop    DWORD PTR [rax+rax*1+0x0]
  4080e0:	mov    rsi,QWORD PTR [rcx]
  4080e3:	mov    rsi,QWORD PTR [rsi]
  4080e6:	cmp    rsi,rax
  4080e9:	cmovl  rax,rsi
  4080ed:	add    rcx,0x8
  4080f1:	cmp    rcx,rdx
  4080f4:	jne    4080e0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1e0>
  4080f6:	cmp    r14,rax
  4080f9:	jg     4080c0 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x1c0>
  4080fb:	mov    QWORD PTR [r15+0x68],rax
  4080ff:	mov    rdi,QWORD PTR [rsp+0x8]
  408104:	mov    rax,QWORD PTR [rdi]
  408107:	jmp    407f30 <_ZN15broadcast_bench7produceILb0E16DisruptorAdapterEEmRT0_mRNS_13RetryWatchdogE+0x30>
  40810c:	xor    r12d,r12d
  40810f:	mov    rax,r12
  408112:	add    rsp,0x18
  408116:	pop    rbx
  408117:	pop    r12
  408119:	pop    r13
  40811b:	pop    r14
  40811d:	pop    r15
  40811f:	pop    rbp
  408120:	ret
  408121:	mov    edi,0x1
  408126:	call   400450 <__cxa_allocate_exception@plt>
  40812b:	mov    esi,0x41c0a0
  408130:	mov    rdi,rax
  408133:	xor    edx,edx
  408135:	call   400710 <__cxa_throw@plt>
  40813a:	mov    edi,0x10
  40813f:	call   400450 <__cxa_allocate_exception@plt>
  408144:	mov    rbx,rax
  408147:	mov    esi,0x41bffb
  40814c:	mov    rdi,rax
  40814f:	call   400410 <_ZNSt13runtime_errorC1EPKc@plt>
  408154:	mov    esi,0x422dc0
  408159:	mov    edx,0x400550
  40815e:	mov    rdi,rbx
  408161:	call   400710 <__cxa_throw@plt>
  408166:	mov    r14,rax
  408169:	mov    rdi,rbx
  40816c:	call   4004d0 <__cxa_free_exception@plt>
  408171:	mov    rdi,r14
  408174:	call   400730 <_Unwind_Resume@plt>
