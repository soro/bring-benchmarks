	.file	"spsc_codegen.cpp"
	.intel_syntax noprefix
	.text
	.p2align 4
	.globl	"spsc_write"
	.type	"spsc_write", @function
"spsc_write":
.LFB5683:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+24]
	je	.L6
.L2:
	mov	rdx, rax
	movdqu	xmm0, XMMWORD PTR [rsi]
	mov	rcx, QWORD PTR [rdi]
	and	edx, 16383
	sal	rdx, 6
	movups	XMMWORD PTR [rcx+576+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+16]
	movups	XMMWORD PTR [rcx+592+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+32]
	movups	XMMWORD PTR [rcx+608+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+48]
	movups	XMMWORD PTR [rcx+624+rdx], xmm0
	lea	rdx, [rax+1]
	sal	rax, 4
	mov	QWORD PTR [rdi+16], rdx
	and	eax, 448
	mov	QWORD PTR [rcx+rax], rdx
	mov	edx, 1
.L1:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L6:
	mov	rax, QWORD PTR [rdi]
	xor	edx, edx
	mov	rcx, QWORD PTR [rax+512]
	add	rcx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rcx
	cmp	rcx, rax
	jne	.L2
	jmp	.L1
	.cfi_endproc
.LFE5683:
	.size	"spsc_write", .-"spsc_write"
	.p2align 4
	.globl	"spsc_read"
	.type	"spsc_read", @function
"spsc_read":
.LFB5684:
	.cfi_startproc
	mov	rcx, QWORD PTR [rdi+16]
	cmp	rcx, QWORD PTR [rdi+32]
	je	.L14
.L8:
	mov	rax, rcx
	mov	rdx, QWORD PTR [rdi]
	add	rcx, 1
	and	eax, 16383
	sal	rax, 6
	lea	rdx, [rdx+576+rax]
	mov	rax, QWORD PTR [rsi]
	add	rax, QWORD PTR [rdx]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+8]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+16]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+24]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+32]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+40]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+48]
	mov	QWORD PTR [rsi], rax
	add	rax, QWORD PTR [rdx+56]
	mov	QWORD PTR [rsi], rax
	mov	eax, 1
	mov	QWORD PTR [rdi+16], rcx
.L7:
	ret
	.p2align 4,,10
	.p2align 3
.L14:
	mov	rax, QWORD PTR [rdi+40]
	cmp	rcx, rax
	je	.L15
.L9:
	mov	rdx, QWORD PTR [rdi+24]
	cmp	rdx, rcx
	je	.L10
	sub	rdx, rcx
.L11:
	sub	rax, rcx
	cmp	rax, rdx
	cmova	rax, rdx
	add	rax, rcx
	mov	QWORD PTR [rdi+32], rax
	jmp	.L8
.L15:
	mov	rax, QWORD PTR [rdi]
	mov	QWORD PTR [rax+512], rcx
	mov	rax, QWORD PTR [rdi+40]
	mov	rcx, QWORD PTR [rdi+16]
	add	rax, 4096
	mov	QWORD PTR [rdi+40], rax
	jmp	.L9
.L10:
	mov	rax, rcx
	sal	rax, 4
	and	eax, 448
	add	rax, QWORD PTR [rdi]
	mov	r8, QWORD PTR [rax]
	xor	eax, eax
	mov	rdx, r8
	mov	rcx, QWORD PTR [rdi+16]
	sub	rdx, rcx
	lea	r9, [rdx-1]
	cmp	r9, 16383
	ja	.L7
	mov	QWORD PTR [rdi+24], r8
	mov	rax, QWORD PTR [rdi+40]
	jmp	.L11
	.cfi_endproc
.LFE5684:
	.size	"spsc_read", .-"spsc_read"
	.p2align 4
	.globl	"banked_write"
	.type	"banked_write", @function
"banked_write":
.LFB6575:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+24]
	je	.L20
.L17:
	mov	rdx, rax
	movdqu	xmm0, XMMWORD PTR [rsi]
	mov	rcx, QWORD PTR [rdi]
	and	edx, 16383
	sal	rdx, 6
	movups	XMMWORD PTR [rcx+576+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+16]
	movups	XMMWORD PTR [rcx+592+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+32]
	movups	XMMWORD PTR [rcx+608+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+48]
	movups	XMMWORD PTR [rcx+624+rdx], xmm0
	lea	rdx, [rax+1]
	sal	rax, 4
	mov	QWORD PTR [rdi+16], rdx
	and	eax, 448
	mov	QWORD PTR [rcx+rax], rdx
	mov	edx, 1
.L16:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L20:
	mov	rax, QWORD PTR [rdi]
	xor	edx, edx
	mov	rcx, QWORD PTR [rax+512]
	add	rcx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rcx
	cmp	rcx, rax
	jne	.L17
	jmp	.L16
	.cfi_endproc
.LFE6575:
	.size	"banked_write", .-"banked_write"
	.p2align 4
	.globl	"banked_read"
	.type	"banked_read", @function
"banked_read":
.LFB5687:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+32]
	je	.L28
.L22:
	mov	rdx, rax
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	mov	rdx, QWORD PTR [rcx+576+rdx]
	add	QWORD PTR [rsi], rdx
	mov	edx, 1
	mov	QWORD PTR [rdi+16], rax
.L21:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L28:
	mov	rdx, QWORD PTR [rdi+40]
	cmp	rax, rdx
	je	.L29
.L23:
	mov	rcx, QWORD PTR [rdi+24]
	cmp	rcx, rax
	je	.L24
	sub	rcx, rax
.L25:
	sub	rdx, rax
	cmp	rdx, rcx
	cmova	rdx, rcx
	add	rdx, rax
	mov	QWORD PTR [rdi+32], rdx
	jmp	.L22
	.p2align 4,,10
	.p2align 3
.L29:
	mov	rdx, QWORD PTR [rdi]
	mov	QWORD PTR [rdx+512], rax
	mov	rax, QWORD PTR [rdi+40]
	lea	rdx, [rax+4096]
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+40], rdx
	jmp	.L23
	.p2align 4,,10
	.p2align 3
.L24:
	sal	rax, 4
	xor	edx, edx
	and	eax, 448
	add	rax, QWORD PTR [rdi]
	mov	r8, QWORD PTR [rax]
	mov	rcx, r8
	mov	rax, QWORD PTR [rdi+16]
	sub	rcx, rax
	lea	r9, [rcx-1]
	cmp	r9, 16383
	ja	.L21
	mov	QWORD PTR [rdi+24], r8
	mov	rdx, QWORD PTR [rdi+40]
	jmp	.L25
	.cfi_endproc
.LFE5687:
	.size	"banked_read", .-"banked_read"
	.p2align 4
	.globl	"banked_write_batch"
	.type	"banked_write_batch", @function
"banked_write_batch":
.LFB5696:
	.cfi_startproc
	mov	rcx, rdx
	test	rdx, rdx
	je	.L42
	mov	r8, QWORD PTR [rdi+16]
	mov	rax, QWORD PTR [rdi+24]
	mov	r9, rsi
	mov	r10, rdx
	cmp	r8, rax
	je	.L32
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, rcx
	jb	.L44
.L33:
	cmp	r10, rdx
	mov	rcx, rdx
	cmovbe	rcx, r10
.L34:
	sub	rsp, 40
	.cfi_def_cfa_offset 48
	mov	rax, r9
	mov	r9, QWORD PTR [rdi]
	sal	rsi, 6
	mov	rdx, rcx
	mov	QWORD PTR [rsp+16], rdi
	sal	rdx, 6
	lea	rdi, [r9+576+rsi]
	mov	rsi, rax
	mov	QWORD PTR [rsp], rcx
	mov	QWORD PTR [rsp+24], r8
	mov	QWORD PTR [rsp+8], r9
	call	"memcpy"
	mov	r8, QWORD PTR [rsp+24]
	mov	rcx, QWORD PTR [rsp]
	mov	r10, QWORD PTR [rsp+16]
	mov	r9, QWORD PTR [rsp+8]
	mov	rax, r8
	lea	rdi, [rcx+r8]
	and	eax, 3
	mov	QWORD PTR [r10+16], rdi
	lea	rsi, [rcx+3+rax]
	mov	eax, 8
	shr	rsi, 2
	cmp	rsi, rax
	cmova	rsi, rax
	shr	r8, 2
	xor	edx, edx
	.p2align 5
	.p2align 4
	.p2align 3
.L35:
	lea	rax, [r8+rdx]
	add	rdx, 1
	and	eax, 7
	sal	rax, 6
	mov	QWORD PTR [r9+rax], rdi
	cmp	rdx, rsi
	jb	.L35
	mov	rax, rcx
	add	rsp, 40
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L32:
	mov	rax, QWORD PTR [rdi]
	xor	ecx, ecx
	mov	rax, QWORD PTR [rax+512]
	add	rax, 16384
	mov	r8, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rax
	cmp	rax, r8
	je	.L42
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, r10
	jnb	.L33
	.p2align 4
	.p2align 3
.L44:
	cmp	rdx, rax
	cmovbe	rax, rdx
	mov	rcx, rax
	jmp	.L34
.L42:
	mov	rax, rcx
	ret
	.cfi_endproc
.LFE5696:
	.size	"banked_write_batch", .-"banked_write_batch"
	.p2align 4
	.globl	"dual_write"
	.type	"dual_write", @function
"dual_write":
.LFB5697:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+24]
	je	.L51
.L46:
	mov	rdx, rax
	movdqu	xmm0, XMMWORD PTR [rsi]
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	movups	XMMWORD PTR [rcx+192+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+16]
	movups	XMMWORD PTR [rcx+208+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+32]
	movups	XMMWORD PTR [rcx+224+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+48]
	movups	XMMWORD PTR [rcx+240+rdx], xmm0
	mov	QWORD PTR [rdi+16], rax
	mov	QWORD PTR [rcx], rax
	test	al, 3
	je	.L48
.L49:
	mov	edx, 1
.L45:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L48:
	and	rax, -4
	mov	QWORD PTR [rcx+64], rax
	jmp	.L49
	.p2align 4,,10
	.p2align 3
.L51:
	mov	rax, QWORD PTR [rdi]
	xor	edx, edx
	mov	rcx, QWORD PTR [rax+128]
	add	rcx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rcx
	cmp	rcx, rax
	jne	.L46
	jmp	.L45
	.cfi_endproc
.LFE5697:
	.size	"dual_write", .-"dual_write"
	.p2align 4
	.globl	"dual_read"
	.type	"dual_read", @function
"dual_read":
.LFB5698:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+32]
	je	.L60
.L53:
	mov	rdx, rax
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	mov	rdx, QWORD PTR [rcx+192+rdx]
	add	QWORD PTR [rsi], rdx
	mov	edx, 1
	mov	QWORD PTR [rdi+16], rax
.L52:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L60:
	mov	rdx, QWORD PTR [rdi+40]
	cmp	rax, rdx
	je	.L61
.L54:
	mov	rcx, QWORD PTR [rdi+24]
	cmp	rcx, rax
	je	.L55
	sub	rcx, rax
.L56:
	sub	rdx, rax
	cmp	rdx, rcx
	cmova	rdx, rcx
	add	rdx, rax
	mov	QWORD PTR [rdi+32], rdx
	jmp	.L53
	.p2align 4,,10
	.p2align 3
.L61:
	mov	rdx, QWORD PTR [rdi]
	mov	QWORD PTR [rdx+128], rax
	mov	rax, QWORD PTR [rdi+40]
	lea	rdx, [rax+4096]
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+40], rdx
	jmp	.L54
	.p2align 4,,10
	.p2align 3
.L55:
	mov	rcx, QWORD PTR [rdi]
	mov	r8, QWORD PTR [rcx+64]
	mov	rdx, r8
	sub	rdx, rax
	lea	rax, [rdx-1]
	cmp	rax, 16383
	jbe	.L57
	mov	r8, QWORD PTR [rcx]
.L57:
	mov	rax, QWORD PTR [rdi+16]
	mov	rcx, r8
	xor	edx, edx
	sub	rcx, rax
	lea	r9, [rcx-1]
	cmp	r9, 16383
	ja	.L52
	mov	QWORD PTR [rdi+24], r8
	mov	rdx, QWORD PTR [rdi+40]
	jmp	.L56
	.cfi_endproc
.LFE5698:
	.size	"dual_read", .-"dual_read"
	.p2align 4
	.globl	"dual_write_batch"
	.type	"dual_write_batch", @function
"dual_write_batch":
.LFB5700:
	.cfi_startproc
	mov	rcx, rdx
	test	rdx, rdx
	je	.L73
	mov	r8, QWORD PTR [rdi+16]
	mov	rax, QWORD PTR [rdi+24]
	mov	r9, rsi
	mov	r10, rdx
	cmp	r8, rax
	je	.L64
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, rcx
	jb	.L75
.L65:
	cmp	r10, rdx
	mov	rcx, rdx
	cmovbe	rcx, r10
.L66:
	sub	rsp, 40
	.cfi_def_cfa_offset 48
	mov	r11, QWORD PTR [rdi]
	mov	rdx, rcx
	sal	rsi, 6
	mov	QWORD PTR [rsp+16], rdi
	sal	rdx, 6
	lea	rdi, [r11+192+rsi]
	mov	rsi, r9
	mov	QWORD PTR [rsp+24], r8
	mov	QWORD PTR [rsp+8], r11
	mov	QWORD PTR [rsp], rcx
	call	"memcpy"
	mov	rcx, QWORD PTR [rsp]
	mov	r8, QWORD PTR [rsp+24]
	mov	r10, QWORD PTR [rsp+16]
	add	r8, rcx
	mov	QWORD PTR [r10+16], r8
	mov	rax, r8
	and	eax, 3
	mov	r11, QWORD PTR [rsp+8]
	mov	QWORD PTR [r11], r8
	cmp	rax, rcx
	jb	.L76
	mov	rax, rcx
	add	rsp, 40
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L75:
	cmp	rdx, rax
	cmovbe	rax, rdx
	mov	rcx, rax
	jmp	.L66
	.p2align 4,,10
	.p2align 3
.L76:
	.cfi_def_cfa_offset 48
	and	r8, -4
	mov	rax, rcx
	mov	QWORD PTR [r11+64], r8
	add	rsp, 40
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L64:
	mov	rax, QWORD PTR [rdi]
	xor	ecx, ecx
	mov	rax, QWORD PTR [rax+128]
	add	rax, 16384
	mov	r8, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rax
	cmp	rax, r8
	je	.L73
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, r10
	jnb	.L65
	cmp	rax, rdx
	mov	rcx, rdx
	cmovbe	rcx, rax
	jmp	.L66
.L73:
	mov	rax, rcx
	ret
	.cfi_endproc
.LFE5700:
	.size	"dual_write_batch", .-"dual_write_batch"
	.p2align 4
	.globl	"single_write"
	.type	"single_write", @function
"single_write":
.LFB5701:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+24]
	je	.L81
.L78:
	mov	rdx, rax
	movdqu	xmm0, XMMWORD PTR [rsi]
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	movups	XMMWORD PTR [rcx+128+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+16]
	movups	XMMWORD PTR [rcx+144+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+32]
	movups	XMMWORD PTR [rcx+160+rdx], xmm0
	movdqu	xmm0, XMMWORD PTR [rsi+48]
	movups	XMMWORD PTR [rcx+176+rdx], xmm0
	mov	edx, 1
	mov	QWORD PTR [rdi+16], rax
	mov	QWORD PTR [rcx], rax
.L77:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L81:
	mov	rax, QWORD PTR [rdi]
	xor	edx, edx
	mov	rcx, QWORD PTR [rax+64]
	add	rcx, 16384
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rcx
	cmp	rcx, rax
	jne	.L78
	jmp	.L77
	.cfi_endproc
.LFE5701:
	.size	"single_write", .-"single_write"
	.p2align 4
	.globl	"single_read"
	.type	"single_read", @function
"single_read":
.LFB5702:
	.cfi_startproc
	mov	rax, QWORD PTR [rdi+16]
	cmp	rax, QWORD PTR [rdi+32]
	je	.L89
.L83:
	mov	rdx, rax
	mov	rcx, QWORD PTR [rdi]
	add	rax, 1
	and	edx, 16383
	sal	rdx, 6
	mov	rdx, QWORD PTR [rcx+128+rdx]
	add	QWORD PTR [rsi], rdx
	mov	edx, 1
	mov	QWORD PTR [rdi+16], rax
.L82:
	mov	eax, edx
	ret
	.p2align 4,,10
	.p2align 3
.L89:
	mov	rdx, QWORD PTR [rdi+40]
	cmp	rax, rdx
	je	.L90
.L84:
	mov	rcx, QWORD PTR [rdi+24]
	cmp	rcx, rax
	je	.L85
	sub	rcx, rax
.L86:
	sub	rdx, rax
	cmp	rdx, rcx
	cmova	rdx, rcx
	add	rdx, rax
	mov	QWORD PTR [rdi+32], rdx
	jmp	.L83
	.p2align 4,,10
	.p2align 3
.L90:
	mov	rdx, QWORD PTR [rdi]
	mov	QWORD PTR [rdx+64], rax
	mov	rax, QWORD PTR [rdi+40]
	lea	rdx, [rax+4096]
	mov	rax, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+40], rdx
	jmp	.L84
	.p2align 4,,10
	.p2align 3
.L85:
	mov	rax, QWORD PTR [rdi]
	xor	edx, edx
	mov	r8, QWORD PTR [rax]
	mov	rcx, r8
	mov	rax, QWORD PTR [rdi+16]
	sub	rcx, rax
	lea	r9, [rcx-1]
	cmp	r9, 16383
	ja	.L82
	mov	QWORD PTR [rdi+24], r8
	mov	rdx, QWORD PTR [rdi+40]
	jmp	.L86
	.cfi_endproc
.LFE5702:
	.size	"single_read", .-"single_read"
	.p2align 4
	.globl	"single_write_batch"
	.type	"single_write_batch", @function
"single_write_batch":
.LFB5704:
	.cfi_startproc
	mov	rcx, rdx
	test	rdx, rdx
	je	.L101
	mov	r8, QWORD PTR [rdi+16]
	mov	rax, QWORD PTR [rdi+24]
	mov	r9, rsi
	mov	r10, rdx
	cmp	r8, rax
	je	.L93
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, rcx
	jb	.L103
.L94:
	cmp	r10, rdx
	mov	rcx, rdx
	cmovbe	rcx, r10
.L95:
	sub	rsp, 40
	.cfi_def_cfa_offset 48
	mov	r10, QWORD PTR [rdi]
	mov	rdx, rcx
	sal	rsi, 6
	mov	QWORD PTR [rsp+16], rdi
	sal	rdx, 6
	lea	rdi, [r10+128+rsi]
	mov	rsi, r9
	mov	QWORD PTR [rsp+24], r8
	mov	QWORD PTR [rsp+8], r10
	mov	QWORD PTR [rsp], rcx
	call	"memcpy"
	mov	rcx, QWORD PTR [rsp]
	mov	r8, QWORD PTR [rsp+24]
	mov	r11, QWORD PTR [rsp+16]
	add	r8, rcx
	mov	rax, rcx
	mov	QWORD PTR [r11+16], r8
	mov	r10, QWORD PTR [rsp+8]
	mov	QWORD PTR [r10], r8
	add	rsp, 40
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L93:
	mov	rax, QWORD PTR [rdi]
	xor	ecx, ecx
	mov	rax, QWORD PTR [rax+64]
	add	rax, 16384
	mov	r8, QWORD PTR [rdi+16]
	mov	QWORD PTR [rdi+24], rax
	cmp	rax, r8
	je	.L101
	mov	rsi, r8
	mov	edx, 16384
	sub	rax, r8
	and	esi, 16383
	sub	rdx, rsi
	cmp	rax, r10
	jnb	.L94
	.p2align 4
	.p2align 3
.L103:
	cmp	rdx, rax
	cmovbe	rax, rdx
	mov	rcx, rax
	jmp	.L95
.L101:
	mov	rax, rcx
	ret
	.cfi_endproc
.LFE5704:
	.size	"single_write_batch", .-"single_write_batch"
	.ident	"GCC: (GNU) 16.2.1 20260819 (Red Hat 16.2.1-2)"
	.section	.note.GNU-stack,"",@progbits
