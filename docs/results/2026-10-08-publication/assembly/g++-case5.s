	.file	"spsc_payload_codegen.cpp"
	.intel_syntax noprefix
	.text
	.p2align 4
	.globl	"spsc_payload_write"
	.type	"spsc_payload_write", @function
"spsc_payload_write":
.LFB5687:
	.cfi_startproc
	sub	rsp, 16
	.cfi_def_cfa_offset 24
	mov	QWORD PTR [rsp], rbx
	.cfi_offset 3, -24
	lea	rbx, [rsi+rdx]
	cmp	rsi, rbx
	je	.L1
	mov	QWORD PTR [rsp+8], rbp
	.cfi_offset 6, -16
	mov	r8, rdi
	mov	rcx, rsi
	lea	r11, [rsi+2]
	lea	r10, [rsi+3]
	lea	r9, [rsi+4]
	jmp	.L3
	.p2align 4,,10
	.p2align 3
.L7:
	add	r11, 1
	add	r10, 1
	add	r9, 1
	cmp	rbx, rsi
	je	.L9
	mov	rcx, rsi
.L3:
	mov	rdx, QWORD PTR [r8+16]
	mov	rax, QWORD PTR [r8+24]
.L5:
	cmp	rax, rdx
	je	.L11
.L4:
	mov	rax, rdx
	mov	rdi, QWORD PTR [r8]
	lea	rbp, [rcx+5]
	lea	rsi, [rcx+1]
	and	eax, 16383
	sal	rax, 6
	mov	QWORD PTR [rdi+192+rax], rcx
	mov	QWORD PTR [rdi+232+rax], rbp
	lea	rbp, [rcx+6]
	add	rcx, 7
	mov	QWORD PTR [rdi+200+rax], rsi
	mov	QWORD PTR [rdi+208+rax], r11
	mov	QWORD PTR [rdi+216+rax], r10
	mov	QWORD PTR [rdi+224+rax], r9
	mov	QWORD PTR [rdi+240+rax], rbp
	mov	QWORD PTR [rdi+248+rax], rcx
	lea	rax, [rdx+1]
	mov	QWORD PTR [r8+16], rax
	mov	QWORD PTR [rdi], rax
	test	al, 3
	jne	.L7
	and	rax, -4
	mov	QWORD PTR [rdi+64], rax
	jmp	.L7
	.p2align 4,,10
	.p2align 3
.L11:
	mov	rax, QWORD PTR [r8]
	mov	rax, QWORD PTR [rax+128]
	add	rax, 16384
	mov	rdx, QWORD PTR [r8+16]
	mov	QWORD PTR [r8+24], rax
	cmp	rax, rdx
	jne	.L4
	mov	rax, rdx
	jmp	.L5
	.p2align 4,,10
	.p2align 3
.L9:
	mov	rbp, QWORD PTR [rsp+8]
	.cfi_restore 6
.L1:
	mov	rbx, QWORD PTR [rsp]
	add	rsp, 16
	.cfi_def_cfa_offset 8
	ret
	.cfi_endproc
.LFE5687:
	.size	"spsc_payload_write", .-"spsc_payload_write"
	.ident	"GCC: (GNU) 16.2.1 20260819 (Red Hat 16.2.1-2)"
	.section	.note.GNU-stack,"",@progbits
