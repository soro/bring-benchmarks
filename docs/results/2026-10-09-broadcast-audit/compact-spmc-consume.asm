
/tmp/bring-broadcast-audit/compact:     file format elf64-x86-64


Disassembly of section .text:

000000000040a9a0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE>:
  40a9a0:	push   rbp
  40a9a1:	push   r15
  40a9a3:	push   r14
  40a9a5:	push   r13
  40a9a7:	push   r12
  40a9a9:	push   rbx
  40a9aa:	push   rax
  40a9ab:	mov    r14,rdx
  40a9ae:	mov    rbx,rdi
  40a9b1:	pxor   xmm0,xmm0
  40a9b5:	movdqa XMMWORD PTR [rdi],xmm0
  40a9b9:	mov    QWORD PTR [rdi+0x10],0x0
  40a9c1:	mov    BYTE PTR [rdi+0x18],0x1
  40a9c5:	movdqa XMMWORD PTR [rdi+0x20],xmm0
  40a9ca:	test   rdx,rdx
  40a9cd:	je     40ab27 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x187>
  40a9d3:	mov    rax,QWORD PTR [rsi+0x18]
  40a9d7:	mov    rdx,QWORD PTR [rsi+0x28]
  40a9db:	xor    r15d,r15d
  40a9de:	mov    r12d,0x2000
  40a9e4:	data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  40a9f0:	cmp    rax,rdx
  40a9f3:	je     40aa54 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xb4>
  40a9f5:	mov    rdi,QWORD PTR [rsi+0x10]
  40a9f9:	mov    r8d,eax
  40a9fc:	and    r8d,0x3fff
  40aa03:	shl    r8d,0x6
  40aa07:	movdqu xmm0,XMMWORD PTR [rdi+r8*1]
  40aa0d:	movdqu xmm1,XMMWORD PTR [rdi+r8*1+0x10]
  40aa14:	movdqu xmm2,XMMWORD PTR [rdi+r8*1+0x20]
  40aa1b:	paddq  xmm2,xmm0
  40aa1f:	movdqu xmm0,XMMWORD PTR [rdi+r8*1+0x30]
  40aa26:	paddq  xmm0,xmm1
  40aa2a:	paddq  xmm0,xmm2
  40aa2e:	pshufd xmm1,xmm0,0xee
  40aa33:	paddq  xmm1,xmm0
  40aa37:	movq   rdi,xmm1
  40aa3c:	add    QWORD PTR [rbx+0x8],rdi
  40aa40:	inc    rax
  40aa43:	mov    QWORD PTR [rsi+0x18],rax
  40aa47:	inc    r15
  40aa4a:	cmp    r15,r14
  40aa4d:	jne    40a9f0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x50>
  40aa4f:	jmp    40ab27 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x187>
  40aa54:	mov    rdi,QWORD PTR [rsi+0x20]
  40aa58:	cmp    rax,rdi
  40aa5b:	jne    40aace <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x12e>
  40aa5d:	mov    rdx,QWORD PTR [rsi]
  40aa60:	mov    rdi,QWORD PTR [rdx+0x40]
  40aa64:	mov    r8,rax
  40aa67:	sub    r8,rdi
  40aa6a:	cmp    r8,0xffffffffffffbfff
  40aa71:	ja     40aac6 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x126>
  40aa73:	mov    rdi,QWORD PTR [rdx]
  40aa76:	sub    rax,rdi
  40aa79:	cmp    rax,0xffffffffffffc000
  40aa7f:	jae    40aac6 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x126>
  40aa81:	mov    eax,DWORD PTR [rcx+0x10]
  40aa84:	inc    eax
  40aa86:	mov    DWORD PTR [rcx+0x10],eax
  40aa89:	test   eax,0x3ff
  40aa8e:	jne    40aab9 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x119>
  40aa90:	mov    rax,QWORD PTR [rcx]
  40aa93:	movzx  eax,BYTE PTR [rax]
  40aa96:	cmp    al,0x1
  40aa98:	je     40ab45 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1a5>
  40aa9e:	mov    r13,rsi
  40aaa1:	mov    rbp,rcx
  40aaa4:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40aaa9:	mov    rcx,rbp
  40aaac:	cmp    rax,QWORD PTR [rbp+0x8]
  40aab0:	mov    rsi,r13
  40aab3:	jge    40ab5b <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1bb>
  40aab9:	mov    rax,QWORD PTR [rsi+0x18]
  40aabd:	mov    rdx,QWORD PTR [rsi+0x28]
  40aac1:	jmp    40a9f0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x50>
  40aac6:	mov    QWORD PTR [rsi+0x20],rdi
  40aaca:	mov    rax,QWORD PTR [rsi+0x18]
  40aace:	mov    rdx,QWORD PTR [rsi+0x30]
  40aad2:	cmp    rax,rdx
  40aad5:	jne    40ab0e <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x16e>
  40aad7:	mov    rdx,QWORD PTR [rsi]
  40aada:	lea    edi,[rax-0x1]
  40aadd:	shr    eax,0x7
  40aae0:	and    eax,0x40
  40aae3:	lock inc QWORD PTR [rdx+rax*1+0x80]
  40aaec:	shr    edi,0x7
  40aaef:	and    edi,0x40
  40aaf2:	lock dec QWORD PTR [rdx+rdi*1+0x80]
  40aafb:	mov    rdx,QWORD PTR [rsi+0x30]
  40aaff:	add    rdx,r12
  40ab02:	mov    QWORD PTR [rsi+0x30],rdx
  40ab06:	mov    rax,QWORD PTR [rsi+0x18]
  40ab0a:	mov    rdi,QWORD PTR [rsi+0x20]
  40ab0e:	sub    rdi,rax
  40ab11:	sub    rdx,rax
  40ab14:	cmp    rdx,rdi
  40ab17:	cmovae rdx,rdi
  40ab1b:	add    rdx,rax
  40ab1e:	mov    QWORD PTR [rsi+0x28],rdx
  40ab22:	jmp    40a9f5 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x55>
  40ab27:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40ab2c:	mov    QWORD PTR [rbx+0x20],rax
  40ab30:	mov    QWORD PTR [rbx],r14
  40ab33:	mov    rax,rbx
  40ab36:	add    rsp,0x8
  40ab3a:	pop    rbx
  40ab3b:	pop    r12
  40ab3d:	pop    r13
  40ab3f:	pop    r14
  40ab41:	pop    r15
  40ab43:	pop    rbp
  40ab44:	ret
  40ab45:	mov    edi,0x1
  40ab4a:	call   400420 <__cxa_allocate_exception@plt>
  40ab4f:	mov    r14,rax
  40ab52:	mov    esi,0x419fc0
  40ab57:	xor    edx,edx
  40ab59:	jmp    40ab7f <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1df>
  40ab5b:	mov    edi,0x10
  40ab60:	call   400420 <__cxa_allocate_exception@plt>
  40ab65:	mov    r14,rax
  40ab68:	mov    esi,0x419f1f
  40ab6d:	mov    rdi,rax
  40ab70:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40ab75:	mov    edx,0x400520
  40ab7a:	mov    esi,0x420dc0
  40ab7f:	mov    rdi,r14
  40ab82:	call   4006d0 <__cxa_throw@plt>
  40ab87:	mov    r15,rax
  40ab8a:	mov    rdi,r14
  40ab8d:	call   4004a0 <__cxa_free_exception@plt>
  40ab92:	jmp    40ab97 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1f7>
  40ab94:	mov    r15,rax
  40ab97:	cmp    QWORD PTR [rbx+0x28],0x0
  40ab9c:	je     40abaa <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x20a>
  40ab9e:	add    rbx,0x28
  40aba2:	mov    rdi,rbx
  40aba5:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  40abaa:	mov    rdi,r15
  40abad:	call   4006f0 <_Unwind_Resume@plt>
