
/tmp/bring-broadcast-audit/light-native:     file format elf64-x86-64


Disassembly of section .text:

000000000040bb60 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE>:
  40bb60:	push   rbp
  40bb61:	push   r15
  40bb63:	push   r14
  40bb65:	push   r13
  40bb67:	push   r12
  40bb69:	push   rbx
  40bb6a:	push   rax
  40bb6b:	mov    r14,rdx
  40bb6e:	mov    rbx,rdi
  40bb71:	pxor   xmm0,xmm0
  40bb75:	movdqa XMMWORD PTR [rdi],xmm0
  40bb79:	mov    QWORD PTR [rdi+0x10],0x0
  40bb81:	mov    BYTE PTR [rdi+0x18],0x1
  40bb85:	movdqa XMMWORD PTR [rdi+0x20],xmm0
  40bb8a:	mov    r15,QWORD PTR fs:0x0
  40bb93:	movdqu XMMWORD PTR fs:0xfffffffffffffff0,xmm0
  40bb9d:	movdqu XMMWORD PTR fs:0xffffffffffffffe0,xmm0
  40bba7:	movdqu XMMWORD PTR fs:0xffffffffffffffd0,xmm0
  40bbb1:	movdqu XMMWORD PTR fs:0xffffffffffffffc0,xmm0
  40bbbb:	movdqu XMMWORD PTR fs:0xffffffffffffffb0,xmm0
  40bbc5:	movdqu XMMWORD PTR fs:0xffffffffffffffa0,xmm0
  40bbcf:	movdqu XMMWORD PTR fs:0xffffffffffffff90,xmm0
  40bbd9:	movdqu XMMWORD PTR fs:0xffffffffffffff80,xmm0
  40bbe3:	test   rdx,rdx
  40bbe6:	je     40bd7e <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x21e>
  40bbec:	mov    rax,QWORD PTR [rsi+0x18]
  40bbf0:	mov    rdx,QWORD PTR [rsi+0x28]
  40bbf4:	xor    r12d,r12d
  40bbf7:	mov    r13d,0x2000
  40bbfd:	nop    DWORD PTR [rax]
  40bc00:	cmp    rax,rdx
  40bc03:	je     40bc64 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x104>
  40bc05:	mov    rdi,QWORD PTR [rsi+0x10]
  40bc09:	mov    r8d,eax
  40bc0c:	and    r8d,0x3fff
  40bc13:	shl    r8d,0x6
  40bc17:	movdqu xmm0,XMMWORD PTR [rdi+r8*1]
  40bc1d:	movdqu xmm1,XMMWORD PTR [rdi+r8*1+0x10]
  40bc24:	movdqu xmm2,XMMWORD PTR [rdi+r8*1+0x20]
  40bc2b:	paddq  xmm2,xmm0
  40bc2f:	movdqu xmm0,XMMWORD PTR [rdi+r8*1+0x30]
  40bc36:	paddq  xmm0,xmm1
  40bc3a:	paddq  xmm0,xmm2
  40bc3e:	pshufd xmm1,xmm0,0xee
  40bc43:	paddq  xmm1,xmm0
  40bc47:	movq   rdi,xmm1
  40bc4c:	add    QWORD PTR [rbx+0x8],rdi
  40bc50:	inc    rax
  40bc53:	mov    QWORD PTR [rsi+0x18],rax
  40bc57:	inc    r12
  40bc5a:	cmp    r12,r14
  40bc5d:	jne    40bc00 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xa0>
  40bc5f:	jmp    40bd7e <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x21e>
  40bc64:	mov    rdi,QWORD PTR [rsi+0x20]
  40bc68:	cmp    rax,rdi
  40bc6b:	jne    40bd1c <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1bc>
  40bc71:	mov    rdx,QWORD PTR [rsi]
  40bc74:	inc    QWORD PTR fs:0xffffffffffffff80
  40bc7d:	mov    rdi,QWORD PTR [rdx+0x40]
  40bc81:	mov    r8,rax
  40bc84:	sub    r8,rdi
  40bc87:	cmp    r8,0xffffffffffffbfff
  40bc8e:	ja     40bcf7 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x197>
  40bc90:	inc    QWORD PTR fs:0xffffffffffffff90
  40bc99:	mov    rdi,QWORD PTR [rdx]
  40bc9c:	sub    rax,rdi
  40bc9f:	cmp    rax,0xffffffffffffc000
  40bca5:	jae    40bcfe <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x19e>
  40bca7:	inc    QWORD PTR fs:0xffffffffffffffc0
  40bcb0:	mov    eax,DWORD PTR [rcx+0x10]
  40bcb3:	inc    eax
  40bcb5:	mov    DWORD PTR [rcx+0x10],eax
  40bcb8:	test   eax,0x3ff
  40bcbd:	jne    40bcea <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x18a>
  40bcbf:	mov    QWORD PTR [rsp],rsi
  40bcc3:	mov    rax,QWORD PTR [rcx]
  40bcc6:	movzx  eax,BYTE PTR [rax]
  40bcc9:	cmp    al,0x1
  40bccb:	je     40be0d <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x2ad>
  40bcd1:	mov    rbp,rcx
  40bcd4:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40bcd9:	mov    rcx,rbp
  40bcdc:	cmp    rax,QWORD PTR [rbp+0x8]
  40bce0:	mov    rsi,QWORD PTR [rsp]
  40bce4:	jge    40be23 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x2c3>
  40bcea:	mov    rax,QWORD PTR [rsi+0x18]
  40bcee:	mov    rdx,QWORD PTR [rsi+0x28]
  40bcf2:	jmp    40bc00 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xa0>
  40bcf7:	mov    eax,0x8
  40bcfc:	jmp    40bd03 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x1a3>
  40bcfe:	mov    eax,0x18
  40bd03:	inc    QWORD PTR fs:[rax-0x80]
  40bd0b:	inc    QWORD PTR fs:0xffffffffffffffa0
  40bd14:	mov    QWORD PTR [rsi+0x20],rdi
  40bd18:	mov    rax,QWORD PTR [rsi+0x18]
  40bd1c:	mov    rdx,QWORD PTR [rsi+0x30]
  40bd20:	cmp    rax,rdx
  40bd23:	jne    40bd65 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x205>
  40bd25:	mov    rdx,QWORD PTR [rsi]
  40bd28:	lea    edi,[rax-0x1]
  40bd2b:	inc    QWORD PTR fs:0xffffffffffffffb8
  40bd34:	shr    eax,0x7
  40bd37:	and    eax,0x40
  40bd3a:	lock inc QWORD PTR [rdx+rax*1+0x80]
  40bd43:	shr    edi,0x7
  40bd46:	and    edi,0x40
  40bd49:	lock dec QWORD PTR [rdx+rdi*1+0x80]
  40bd52:	mov    rdx,QWORD PTR [rsi+0x30]
  40bd56:	add    rdx,r13
  40bd59:	mov    QWORD PTR [rsi+0x30],rdx
  40bd5d:	mov    rax,QWORD PTR [rsi+0x18]
  40bd61:	mov    rdi,QWORD PTR [rsi+0x20]
  40bd65:	sub    rdi,rax
  40bd68:	sub    rdx,rax
  40bd6b:	cmp    rdx,rdi
  40bd6e:	cmovae rdx,rdi
  40bd72:	add    rdx,rax
  40bd75:	mov    QWORD PTR [rsi+0x28],rdx
  40bd79:	jmp    40bc05 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0xa5>
  40bd7e:	lea    r15,[r15-0x80]
  40bd85:	call   400600 <_ZNSt6chrono3_V212steady_clock3nowEv@plt>
  40bd8a:	mov    QWORD PTR [rbx+0x20],rax
  40bd8e:	call   400620 <sched_getcpu@plt>
  40bd93:	cdqe
  40bd95:	shl    rax,0x8
  40bd99:	movups xmm0,XMMWORD PTR [r15]
  40bd9d:	movups xmm1,XMMWORD PTR [r15+0x10]
  40bda2:	movups xmm2,XMMWORD PTR [r15+0x20]
  40bda7:	movups xmm3,XMMWORD PTR [r15+0x30]
  40bdac:	movups XMMWORD PTR [rax+0x423500],xmm0
  40bdb3:	movups XMMWORD PTR [rax+0x423510],xmm1
  40bdba:	movups XMMWORD PTR [rax+0x423520],xmm2
  40bdc1:	movups XMMWORD PTR [rax+0x423530],xmm3
  40bdc8:	movups xmm0,XMMWORD PTR [r15+0x40]
  40bdcd:	movups XMMWORD PTR [rax+0x423540],xmm0
  40bdd4:	movups xmm0,XMMWORD PTR [r15+0x50]
  40bdd9:	movups XMMWORD PTR [rax+0x423550],xmm0
  40bde0:	movups xmm0,XMMWORD PTR [r15+0x60]
  40bde5:	movups XMMWORD PTR [rax+0x423560],xmm0
  40bdec:	movups xmm0,XMMWORD PTR [r15+0x70]
  40bdf1:	movups XMMWORD PTR [rax+0x423570],xmm0
  40bdf8:	mov    QWORD PTR [rbx],r14
  40bdfb:	mov    rax,rbx
  40bdfe:	add    rsp,0x8
  40be02:	pop    rbx
  40be03:	pop    r12
  40be05:	pop    r13
  40be07:	pop    r14
  40be09:	pop    r15
  40be0b:	pop    rbp
  40be0c:	ret
  40be0d:	mov    edi,0x1
  40be12:	call   400450 <__cxa_allocate_exception@plt>
  40be17:	mov    r14,rax
  40be1a:	mov    esi,0x41c0a0
  40be1f:	xor    edx,edx
  40be21:	jmp    40be47 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x2e7>
  40be23:	mov    edi,0x10
  40be28:	call   400450 <__cxa_allocate_exception@plt>
  40be2d:	mov    r14,rax
  40be30:	mov    esi,0x41bffb
  40be35:	mov    rdi,rax
  40be38:	call   400410 <_ZNSt13runtime_errorC1EPKc@plt>
  40be3d:	mov    edx,0x400550
  40be42:	mov    esi,0x422dc0
  40be47:	mov    rdi,r14
  40be4a:	call   400710 <__cxa_throw@plt>
  40be4f:	mov    r15,rax
  40be52:	mov    rdi,r14
  40be55:	call   4004d0 <__cxa_free_exception@plt>
  40be5a:	jmp    40be5f <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x2ff>
  40be5c:	mov    r15,rax
  40be5f:	cmp    QWORD PTR [rbx+0x28],0x0
  40be64:	je     40be72 <_ZN15broadcast_bench7consumeILb0EN5bring9SpmcQueueINS_7PayloadELm16384ELm2ELm8ELm64EmE6ReaderEEENS_12ReaderResultERT0_mRNS_13RetryWatchdogE+0x312>
  40be66:	add    rbx,0x28
  40be6a:	mov    rdi,rbx
  40be6d:	call   4004f0 <_ZNSt15__exception_ptr13exception_ptr10_M_releaseEv@plt>
  40be72:	mov    rdi,r15
  40be75:	call   400730 <_Unwind_Resume@plt>
