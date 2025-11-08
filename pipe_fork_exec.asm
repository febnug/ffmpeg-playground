; nasm -felf64 pipe_fork_exec.asm -o pipe_fork_exec.o
; gcc -no-pie pipe_fork_exec.o -o pipe_fork_exec
; ./pipe_fork_exec
;
; Note: program contoh ini hanya demonstrasi: parent menutup pipe tanpa menulis
; — kamu bisa mengganti bagian parent untuk write() data ke ffmpeg stdin.

global main
extern pipe, fork, dup2, close, execlp, write, _exit

section .data
cmd:     db 'ffmpeg',0
arg0:    db 'ffmpeg',0
arg1:    db '-i',0
arg2:    db '-',0
arg3:    db 'out.mp4',0
nullptr: dq 0

section .bss
; nothing

section .text
main:
    ; --- allocate space on stack for int pipefd[2] ---
    sub rsp, 16           ; keep 16-byte aligned
    lea rdi, [rsp]        ; &pipefd -> arg to pipe()
    call pipe
    ; return value in rax, pipefd[0] stored at [rsp], pipefd[1] at [rsp+8]

    ; call fork()
    call fork
    cmp rax, 0
    je .child
    ; parent
    ; parent: close read-end, (optionally) write to write-end, then close and exit
    mov rdi, [rsp]        ; pipefd[0]
    call close
    ; (demo) we won't write data here; just close write-end and exit
    mov rdi, [rsp+8]      ; pipefd[1]
    call close

    ; exit(0)
    mov edi, 0
    call _exit

.child:
    ; child: dup2(pipefd[0], 0) ; stdin <- read-end
    mov rdi, [rsp]        ; pipefd[0]
    mov rsi, 0            ; newfd = 0 (stdin)
    call dup2

    ; close both fds
    mov rdi, [rsp]
    call close
    mov rdi, [rsp+8]
    call close

    ; prepare args and call execlp("ffmpeg", "ffmpeg", "-i", "-", "out.mp4", NULL)
    ; execlp signature: execlp(const char *file, const char *arg0, ..., NULL)
    mov rdi, cmd          ; file
    mov rsi, arg0         ; arg0
    mov rdx, arg1         ; arg1 ("-i")
    mov rcx, arg2         ; arg2 ("-")
    mov r8,  arg3         ; arg3 ("out.mp4")
    mov r9,  0            ; NULL terminator
    call execlp

    ; if execlp fails:
    mov edi, 1
    call _exit
