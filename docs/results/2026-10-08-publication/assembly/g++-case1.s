	.file	"spsc_payload_codegen.cpp"
	.intel_syntax noprefix
	.text
	.p2align 4
	.globl	"spsc_payload_write"
	.type	"spsc_payload_write", @function
"spsc_payload_write":
.LFB5687:
	.cfi_startproc
	test	rdx, rdx
	je	.L1
	lea	r9, [rsi+rdx]
	lea	rcx, [rsp-72]
	.p2align 4
	.p2align 3
.L7:
	lea	rax, [rsi+2]
	lea	r8, [rsi+1]
	mov	QWORD PTR [rsp-72], rsi
	mov	rdx, QWORD PTR [rdi+24]
	mov	QWORD PTR [rsp-56], rax
	lea	rax, [rsi+3]
	mov	QWORD PTR [rsp-48], rax
	lea	rax, [rsi+4]
	mov	QWORD PTR [rsp-40], rax
	lea	rax, [rsi+5]
	mov	QWORD PTR [rsp-32], rax
	lea	rax, [rsi+6]
	add	rsi, 7
	mov	QWORD PTR [rsp-64], r8
	mov	QWORD PTR [rsp-16], rsi
	mov	QWORD PTR [rsp-24], rax
	mov	rax, QWORD PTR [rdi+16]
.L4:
	cmp	rax, rdx
	je	.L13
.L3:
	mov	rdx, rax
	mov	rsi, QWORD PTR [rdi]
	movdqa	xmm0, XMMWORD PTR [rcx]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	movups	XMMWORD PTR [rsi+192+rdx], xmm0
	movdqa	xmm0, XMMWORD PTR [rcx+16]
	movups	XMMWORD PTR [rsi+208+rdx], xmm0
	movdqa	xmm0, XMMWORD PTR [rcx+32]
	movups	XMMWORD PTR [rsi+224+rdx], xmm0
	movdqa	xmm0, XMMWORD PTR [rcx+48]
	movups	XMMWORD PTR [rsi+240+rdx], xmm0
	mov	QWORD PTR [rdi+16], rax
	mov	QWORD PTR [rsi], rax
	test	al, 3
	je	.L14
	cmp	r9, r8
	jne	.L6
.L1:
	ret
	.p2align 4,,10
	.p2align 3
.L14:
	and	rax, -4
	mov	QWORD PTR [rsi+64], rax
	cmp	r9, r8
	je	.L15
.L6:
	mov	rsi, r8
	jmp	.L7
	.p2align 4,,10
	.p2align 3
.L13:
	mov	rax, QWORD PTR [rdi]
	mov	rdx, QWORD PTR [rax+128]
	add	rdx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rdx
	cmp	rdx, rax
	je	.L4
	jmp	.L3
	.p2align 4,,10
	.p2align 3
.L15:
	ret
	.cfi_endproc
.LFE5687:
	.size	"spsc_payload_write", .-"spsc_payload_write"
	.ident	"GCC: (GNU) 16.2.1 20260819 (Red Hat 16.2.1-2)"
	.section	.note.GNU-stack,"",@progbits
