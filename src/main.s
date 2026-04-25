.global _start
.align 2

.data
	.set SYS_EXIT, 1

.text
_start:
	mov     x0, #0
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
