.global _start
.align 2

.data
	.set STDOUT, 1
	.set SYS_EXIT, 1
	.set SYS_WRITE, 4

	help_msg: .ascii "Usage: hexdump <path>\n"
	help_msg_end:
	.set help_msg_len, help_msg_end - help_msg

.text
_start:
	cmp     x0, #2
	blt     _show_help

	mov     x0, #0
	b       _exit

/*
_show_help: Exit program after showing help message. Mainly used when the user doesn't provide valid arguments
Clobbers: x0, x16
*/
_show_help:
	; print help_msg to stdout
	mov     x0, #STDOUT
	adrp    x1, help_msg@PAGE
	add     x1, x1, help_msg@PAGEOFF
	mov     x2, #help_msg_len
	mov     x16, #SYS_WRITE
	svc     #0x80

	mov     x0, #1
	b       _exit

/*
_exit: Main exit for program
Input:
	x0 - exit code
Clobbers: x16
*/
_exit:
	mov     x16, #SYS_EXIT
	svc     #0x80
