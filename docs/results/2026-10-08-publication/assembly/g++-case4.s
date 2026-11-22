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
	je	.L13
	push	r12
	.cfi_def_cfa_offset 16
	.cfi_offset 12, -16
	mov	rcx, rsi
	lea	r11, [rsi+3]
	lea	r10, [rsi+4]
	push	rbp
	.cfi_def_cfa_offset 24
	.cfi_offset 6, -24
	lea	r9, [rsi+5]
	lea	rbp, [rsi+rdx]
	push	rbx
	.cfi_def_cfa_offset 32
	.cfi_offset 3, -32
	lea	r8, [rsi+6]
	lea	rbx, [rsi+2]
	jmp	.L6
	.p2align 4,,10
	.p2align 3
.L5:
	add	rbx, 1
	add	r11, 1
	add	r10, 1
	add	r9, 1
	add	r8, 1
	cmp	r12, rbp
	je	.L17
	mov	rcx, r12
.L6:
	mov	rdx, QWORD PTR [rdi+16]
	mov	rax, QWORD PTR [rdi+24]
.L4:
	cmp	rdx, rax
	je	.L18
.L3:
	mov	rax, rdx
	mov	rsi, QWORD PTR [rdi]
	lea	r12, [rcx+1]
	and	eax, 16383
	sal	rax, 6
	mov	QWORD PTR [rsi+192+rax], rcx
	add	rcx, 7
	mov	QWORD PTR [rsi+200+rax], r12
	mov	QWORD PTR [rsi+208+rax], rbx
	mov	QWORD PTR [rsi+216+rax], r11
	mov	QWORD PTR [rsi+224+rax], r10
	mov	QWORD PTR [rsi+232+rax], r9
	mov	QWORD PTR [rsi+240+rax], r8
	mov	QWORD PTR [rsi+248+rax], rcx
	lea	rax, [rdx+1]
	mov	QWORD PTR [rdi+16], rax
	mov	QWORD PTR [rsi], rax
	test	al, 3
	jne	.L5
	and	rax, -4
	mov	QWORD PTR [rsi+64], rax
	jmp	.L5
	.p2align 4,,10
	.p2align 3
.L18:
	mov	rax, QWORD PTR [rdi]
	mov	rax, QWORD PTR [rax+128]
	add	rax, 16384
	mov	rdx, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rax
	cmp	rax, rdx
	je	.L4
	jmp	.L3
.L17:
	pop	rbx
	.cfi_def_cfa_offset 24
	pop	rbp
	.cfi_def_cfa_offset 16
	pop	r12
	.cfi_def_cfa_offset 8
	ret
.L13:
	.cfi_restore 3
	.cfi_restore 6
	.cfi_restore 12
	ret
	.cfi_endproc
.LFE5687:
	.size	"spsc_payload_write", .-"spsc_payload_write"
	.ident	"GCC: (GNU) 16.2.1 20260819 (Red Hat 16.2.1-2)"
	.section	.note.GNU-stack,"",@progbits
