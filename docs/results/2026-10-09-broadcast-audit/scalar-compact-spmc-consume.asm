
/tmp/bring-broadcast-audit/scalar-compact:     file format elf64-x86-64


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
  40a9b1:	xorps  xmm0,xmm0
  40a9b4:	movaps XMMWORD PTR [rdi],xmm0
  40a9b7:	mov    QWORD PTR [rdi+0x10],0x0
  40a9bf:	mov    BYTE PTR [rdi+0x18],0x1
  40a9c3:	movaps XMMWORD PTR [rdi+0x20],xmm0
  40a9c7:	test   rdx,rdx
  40a9ca:	je     40ab1d <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x17d>
  40a9d0:	mov    rax,QWORD PTR [rsi+0x18]
  40a9d4:	mov    rdx,QWORD PTR [rsi+0x28]
  40a9d8:	xor    r15d,r15d
  40a9db:	mov    r12d,0x2000
  40a9e1:	data16 data16 data16 data16 data16 cs nop WORD PTR [rax+rax*1+0x0]
  40a9f0:	cmp    rax,rdx
  40a9f3:	je     40aa4a <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xaa>
  40a9f5:	mov    rdi,QWORD PTR [rsi+0x10]
  40a9f9:	mov    r8d,eax
  40a9fc:	and    r8d,0x3fff
  40aa03:	shl    r8d,0x6
  40aa07:	mov    r9,QWORD PTR [rbx+0x8]
  40aa0b:	add    r9,QWORD PTR [rdi+r8*1]
  40aa0f:	add    r9,QWORD PTR [rdi+r8*1+0x8]
  40aa14:	add    r9,QWORD PTR [rdi+r8*1+0x10]
  40aa19:	add    r9,QWORD PTR [rdi+r8*1+0x18]
  40aa1e:	add    r9,QWORD PTR [rdi+r8*1+0x20]
  40aa23:	add    r9,QWORD PTR [rdi+r8*1+0x28]
  40aa28:	add    r9,QWORD PTR [rdi+r8*1+0x30]
  40aa2d:	add    r9,QWORD PTR [rdi+r8*1+0x38]
  40aa32:	mov    QWORD PTR [rbx+0x8],r9
  40aa36:	inc    rax
  40aa39:	mov    QWORD PTR [rsi+0x18],rax
  40aa3d:	inc    r15
  40aa40:	cmp    r15,r14
  40aa43:	jne    40a9f0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x50>
  40aa45:	jmp    40ab1d <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x17d>
  40aa4a:	mov    rdi,QWORD PTR [rsi+0x20]
  40aa4e:	cmp    rax,rdi
  40aa51:	jne    40aac4 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x124>
  40aa53:	mov    rdx,QWORD PTR [rsi]
  40aa56:	mov    rdi,QWORD PTR [rdx+0x40]
  40aa5a:	mov    r8,rax
  40aa5d:	sub    r8,rdi
  40aa60:	cmp    r8,0xffffffffffffbfff
  40aa67:	ja     40aabc <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x11c>
  40aa69:	mov    rdi,QWORD PTR [rdx]
  40aa6c:	sub    rax,rdi
  40aa6f:	cmp    rax,0xffffffffffffc000
  40aa75:	jae    40aabc <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x11c>
  40aa77:	mov    eax,DWORD PTR [rcx+0x10]
  40aa7a:	inc    eax
  40aa7c:	mov    DWORD PTR [rcx+0x10],eax
  40aa7f:	test   eax,0x3ff
  40aa84:	jne    40aaaf <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x10f>
  40aa86:	mov    rax,QWORD PTR [rcx]
  40aa89:	movzx  eax,BYTE PTR [rax]
  40aa8c:	cmp    al,0x1
  40aa8e:	je     40ab3b <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19b>
  40aa94:	mov    r13,rsi
  40aa97:	mov    rbp,rcx
  40aa9a:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40aa9f:	mov    rcx,rbp
  40aaa2:	cmp    rax,QWORD PTR [rbp+0x8]
  40aaa6:	mov    rsi,r13
  40aaa9:	jge    40ab51 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1b1>
  40aaaf:	mov    rax,QWORD PTR [rsi+0x18]
  40aab3:	mov    rdx,QWORD PTR [rsi+0x28]
  40aab7:	jmp    40a9f0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x50>
  40aabc:	mov    QWORD PTR [rsi+0x20],rdi
  40aac0:	mov    rax,QWORD PTR [rsi+0x18]
  40aac4:	mov    rdx,QWORD PTR [rsi+0x30]
  40aac8:	cmp    rax,rdx
  40aacb:	jne    40ab04 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x164>
  40aacd:	mov    rdx,QWORD PTR [rsi]
  40aad0:	lea    edi,[rax-0x1]
  40aad3:	shr    eax,0x7
  40aad6:	and    eax,0x40
  40aad9:	lock inc QWORD PTR [rdx+rax*1+0x80]
  40aae2:	shr    edi,0x7
  40aae5:	and    edi,0x40
  40aae8:	lock dec QWORD PTR [rdx+rdi*1+0x80]
  40aaf1:	mov    rdx,QWORD PTR [rsi+0x30]
  40aaf5:	add    rdx,r12
  40aaf8:	mov    QWORD PTR [rsi+0x30],rdx
  40aafc:	mov    rax,QWORD PTR [rsi+0x18]
  40ab00:	mov    rdi,QWORD PTR [rsi+0x20]
  40ab04:	sub    rdi,rax
  40ab07:	sub    rdx,rax
  40ab0a:	cmp    rdx,rdi
  40ab0d:	cmovae rdx,rdi
  40ab11:	add    rdx,rax
  40ab14:	mov    QWORD PTR [rsi+0x28],rdx
  40ab18:	jmp    40a9f5 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x55>
  40ab1d:	call   4005d0 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40ab22:	mov    QWORD PTR [rbx+0x20],rax
  40ab26:	mov    QWORD PTR [rbx],r14
  40ab29:	mov    rax,rbx
  40ab2c:	add    rsp,0x8
  40ab30:	pop    rbx
  40ab31:	pop    r12
  40ab33:	pop    r13
  40ab35:	pop    r14
  40ab37:	pop    r15
  40ab39:	pop    rbp
  40ab3a:	ret
  40ab3b:	mov    edi,0x1
  40ab40:	call   400420 <__cxa_allocate_exception@plt>
  40ab45:	mov    r14,rax
  40ab48:	mov    esi,0x419fc0
  40ab4d:	xor    edx,edx
  40ab4f:	jmp    40ab75 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1d5>
  40ab51:	mov    edi,0x10
  40ab56:	call   400420 <__cxa_allocate_exception@plt>
  40ab5b:	mov    r14,rax
  40ab5e:	mov    esi,0x419f1f
  40ab63:	mov    rdi,rax
  40ab66:	call   4003e0 <_ZNSt13runtime_errorC1EPKc@plt>
  40ab6b:	mov    edx,0x400520
  40ab70:	mov    esi,0x420dc0
  40ab75:	mov    rdi,r14
  40ab78:	call   4006d0 <__cxa_throw@plt>
  40ab7d:	mov    r15,rax
  40ab80:	mov    rdi,r14
  40ab83:	call   4004a0 <__cxa_free_exception@plt>
  40ab88:	jmp    40ab8d <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1ed>
  40ab8a:	mov    r15,rax
  40ab8d:	cmp    QWORD PTR [rbx+0x28],0x0
  40ab92:	je     40aba0 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x200>
  40ab94:	add    rbx,0x28
  40ab98:	mov    rdi,rbx
  40ab9b:	call   4004c0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  40aba0:	mov    rdi,r15
  40aba3:	call   4006f0 <_Unwind_Resume@plt>
