.global _start
.align 2

.data
	.set STDIN, 0
	.set STDOUT, 1
	.set STDERR, 2
	.set SYS_EXIT, 1
	.set SYS_READ, 3
	.set SYS_WRITE, 4
	.set SYS_OPEN, 5
	.set O_RDONLY, 0

	help_msg: .ascii "Usage: hexdump <path>\n"
	help_msg_end:
	.set help_msg_len, help_msg_end - help_msg

	file_err_msg: .ascii "An error occured while trying to open the file\n"
	file_err_msg_end:
	.set file_err_msg_len, file_err_msg_end - file_err_msg

	escape: .ascii "\x1b[=7h"
	escape_end:
	.set escape_len, escape_end - escape

.bss
	buff: .space 512
	hex_buff: .space 1537 ; 512 * 3 + 1
	input_buff: .space 512 ; TODO: Check appropiate size

.text
_start:
	cmp     x0, #2
	blt     _show_help

	ldr     x19, [x1, #8]                   ; argv[1]

	mov     x0, x19
	bl      open_file_read
	b.cs    _file_err
	mov     x20, x0

	mov     x0, x20
	bl      print_raw_bytes

	mov     x21, #0
main_loop_condition:
	cmp     x21, #0
	b.eq    main_loop
	b       main_loop_end
main_loop:
	bl      read_input
	b.cs    main_loop_condition
	mov     x22, x0

	; adrp    x0, input_buff@PAGE
	; add     x0, x0, input_buff@PAGEOFF
	; mov     x1, x22
	; bl      print

	adrp    x0, escape@PAGE
	add     x0, x0, escape@PAGEOFF
	mov     x1, #escape_len
	bl      print

	b       main_loop_condition

main_loop_end:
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
print_raw_bytes: Show raw bytes from a file
Input:
	x0 - file descriptor
Output:
	x0 - number of bytes read and shown
Clobbers: x0, x1, x2, x3, x4, w5, w6, w7, w8, x9, x16
*/
print_raw_bytes:
	stp     x29, x30, [sp, #-16]!
	mov     x29, sp

	stp     x19, x20, [sp, #-16]!
	stp     x21, x22, [sp, #-16]!

	mov     x19, x0                         ; file descriptor
	adrp    x20, buff@PAGE
	add     x20, x20, buff@PAGEOFF
	mov     x21, #0                         ; bytes counter
	adrp    x22, hex_buff@PAGE
	add     x22, x22, hex_buff@PAGEOFF
1:
	mov     x0, x19
	mov     x1, x20
	mov     x2, #512
	mov     x16, #SYS_READ
	svc     #0x80
	b.cs    _file_err
	cmp     x0, #0
	b.gt    2f
	b.eq    3f
	b       _file_err
2:
	mov     x9, x0
	add     x21, x21, x9

	mov     x0, x20
	mov     x1, x9
	mov     x2, x22
	bl      format_hex

	mov     x1, x0
	mov     x0, x22
	bl      print

	mov     x0, x20
	mov     x1, x9
	bl      print

	b       1b
3:
	mov     x0, x21

	ldp     x21, x22, [sp], #16
	ldp     x19, x20, [sp], #16
	ldp     x29, x30, [sp], #16
	ret

/*
print: Print out to console using stdout, no formatting is supported
Input:
	x0 - message address
	x1 - message length
Clobbers: x0, x1, x2, x16
*/
print:
	mov     x2, x1
	mov     x1, x0
	mov     x0, #STDOUT
	mov     x16, #SYS_WRITE
	svc     #0x80
	ret

/*
format_hex: Convert raw bytes into hex ASCII representation,
	    it adds a space between each byte representation and
	    also adds a new line character at the end of the buffer
Input:
	x0 - address of raw byte buffer
	x1 - number of bytes to format
	x2 - address of output buffer (caller must ensure capacity: x1 * 3 + 1 bytes)
Output:
	x0 - number of bytes written to output buffer (x1 * 3)
Clobbers: x2, x3, x4, w5, w6, w7, w8
*/
format_hex:
	mov     x3, x0                          ; walking address
	mov     x4, #0                          ; loop counter

	mov     x0, #0                          ; init output counter
1:
	cmp     x4, x1
	b.eq    6f
	ldrb    w5, [x3]

	lsr     w6, w5, #4                      ; high nibble
	and     w7, w5, #0xF                    ; low nibble

	cmp     w6, #9
	b.gt    2f
	add     w6, w6, #0x30
	b       3f
2:
	add     w6, w6, #0x37
3:
	strb    w6, [x2]
	add     x2, x2, #1
	add     x0, x0, #1

	cmp     w7, #9
	b.gt    4f
	add     w7, w7, #0x30
	b       5f
4:
	add     w7, w7, #0x37
5:
	strb    w7, [x2]
	add     x2, x2, #1
	add     x0, x0, #1

	mov     w8, #0x20
	strb    w8, [x2]
	add     x2, x2, #1
	add     x0, x0, #1

	add     x3, x3, #1
	add     x4, x4, #1
	b       1b
6:
	mov     w8, #0x0A
	strb    w8, [x2]
	add     x0, x0, #1

	ret

/*
read_input: Read user input from stdin into input_buff
Output:
	x0 - number of bytes read on success, errno if carry bit is set
Clobbers: x0, x1, x2, x16
*/
read_input:
	stp     x29, x30, [sp, #-16]!
	mov     x29, sp

	mov     x0, #STDIN
	adrp    x1, input_buff@PAGE
	add     x1, x1, input_buff@PAGEOFF
	mov     x2, #512                        ; TODO: Check size
	mov     x16, #SYS_READ
	svc     #0x80

	ldp     x29, x30, [sp], #16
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
