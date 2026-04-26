.global _start
.align 2

.data
	.set STDOUT, 1
	.set STDERR, 2
	.set SYS_EXIT, 1
	.set SYS_WRITE, 4
	.set SYS_OPEN, 5
	.set O_RDONLY, 0

	help_msg: .ascii "Usage: hexdump <path>\n"
	help_msg_end:
	.set help_msg_len, help_msg_end - help_msg

	file_err_msg: .ascii "An error occured while trying to open the file\n"
	file_err_msg_end:
	.set file_err_msg_len, file_err_msg_end - file_err_msg

.text
_start:
	cmp     x0, #2
	blt     _show_help

	ldr     x19, [x1, #8]                   ; argv[1]

	mov     x0, x19
	bl      open_file_read
	b.cs    _file_err

	mov     x0, #0
	b       _exit

/*
open_file_read: Open a file for reading
Input:
	x0 - File path (null-terminated)
Return: A file descriptor (non-negative number) on success, in case of an error, carry bit is set and x0 has the errno
*/
open_file_read:
	; mov     x0, x0
	mov     x1, #O_RDONLY
	mov     x2, #0
	mov     x16, #SYS_OPEN
	svc     #0x80
	ret

/*
_file_err: Exit program after showing file open error message. Used for handling open file error thrown by open_file_read
*/
_file_err:
	; write file_err_msg to stderr
	mov     x0, #STDERR
	adrp    x1, file_err_msg@PAGE
	add     x1, x1, file_err_msg@PAGEOFF
	mov     x2, #file_err_msg_len
	mov     x16, #SYS_WRITE
	svc     #0x80

	mov     x0, #1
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
