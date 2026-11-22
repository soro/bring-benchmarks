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
	push	r13
	.cfi_def_cfa_offset 16
	.cfi_offset 13, -16
	mov	r8, rsi
	push	r12
	.cfi_def_cfa_offset 24
	.cfi_offset 12, -24
	push	rbp
	.cfi_def_cfa_offset 32
	.cfi_offset 6, -32
	lea	rbp, [rsi+rdx]
	push	rbx
	.cfi_def_cfa_offset 40
	.cfi_offset 3, -40
	jmp	.L6
.L5:
	cmp	rbp, r8
	je	.L17
	.p2align 4
	.p2align 3
.L6:
	mov	rsi, r8
	mov	rax, QWORD PTR [rdi+16]
	mov	rdx, QWORD PTR [rdi+24]
	add	r8, 1
	lea	r13, [rsi+2]
	lea	r12, [rsi+3]
	lea	rbx, [rsi+4]
	lea	r11, [rsi+5]
	lea	r10, [rsi+6]
	lea	r9, [rsi+7]
.L4:
	cmp	rdx, rax
	je	.L18
.L3:
	mov	rdx, rax
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	mov	QWORD PTR [rcx+192+rdx], rsi
	mov	QWORD PTR [rcx+200+rdx], r8
	mov	QWORD PTR [rcx+208+rdx], r13
	mov	QWORD PTR [rcx+216+rdx], r12
	mov	QWORD PTR [rcx+224+rdx], rbx
	mov	QWORD PTR [rcx+232+rdx], r11
	mov	QWORD PTR [rcx+240+rdx], r10
	mov	QWORD PTR [rcx+248+rdx], r9
	mov	QWORD PTR [rdi+16], rax
	mov	QWORD PTR [rcx], rax
	test	al, 3
	jne	.L5
	and	rax, -4
	mov	QWORD PTR [rcx+64], rax
	cmp	rbp, r8
	jne	.L6
.L17:
	pop	rbx
	.cfi_remember_state
	.cfi_def_cfa_offset 32
	pop	rbp
	.cfi_def_cfa_offset 24
	pop	r12
	.cfi_def_cfa_offset 16
	pop	r13
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L18:
	.cfi_restore_state
	mov	rax, QWORD PTR [rdi]
	mov	rdx, QWORD PTR [rax+128]
	add	rdx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rdx
	cmp	rdx, rax
	je	.L4
	jmp	.L3
.L13:
	.cfi_def_cfa_offset 8
	.cfi_restore 3
	.cfi_restore 6
	.cfi_restore 12
	.cfi_restore 13
	ret
	.cfi_endproc
.LFE5687:
	.size	"spsc_payload_write", .-"spsc_payload_write"
	.ident	"GCC: (GNU) 16.2.1 20260819 (Red Hat 16.2.1-2)"
	.section	.note.GNU-stack,"",@progbits
