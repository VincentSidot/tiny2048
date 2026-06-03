use16
STAGE1_LOAD_ADDRESS = 0x0000_7C00

org STAGE1_LOAD_ADDRESS

VGA_TEXT_MODE = 0x03

start:
  cli
  cld

  xor ax, ax
  mov ds, ax
  mov es, ax
  mov ss, ax
  mov sp, STAGE1_LOAD_ADDRESS

  sti

init_vga:
  xor ah, ah
  mov al, VGA_TEXT_MODE
  int 0x10

main:
  call grid
  call draw_board

  .halt:
  hlt
  jmp .halt

; Print message using BIOS teletype output.
; input: ds:si = pointer to a null-terminated string
print:
  lodsb
  test al, al
  jz .done
  mov ah, 0x0E
  mov bh, 0x00
  mov bl, 0x07
  int 0x10
  jmp print
  .done:
  ret

; draw grid
; no arguments
grid:
    ; move cursor to top-left corner
    mov ah, 0x02
    xor bh, bh
    xor dh, dh
    xor dl, dl
    int 0x10
    ; print grid data
    mov cx, 9; prints calls
    .loop:
    push cx
    test cl, 1; check even
    jz .print_row
    mov si, grid_header
    call print
    jmp .end_loop
    .print_row:
    mov si, grid_row
    call print
    .end_loop:
    pop cx
    loop .loop
    ret

; write a number to the cell
; args:
;  ax = number to write
;  bl = column (0-3)
;  bh = row    (0-3)
write_number:
    push ax

    cmp ax, 10
    jb .one_digit

    cmp ax, 1000
    jae .four_or_five_digits

    ; 2 or 3 digits
    mov cl, 2
    jmp .offset_done

    .one_digit:
    mov cl, 3
    jmp .offset_done

    .four_or_five_digits:
    mov cl, 1

    .offset_done:
    ; compute the cursor position
    call compute_position
    mov ah, 0x02
    mov dl, bl ; dl = pos_x
    mov dh, bh ; dh = pos_y
    mov bh, 0x00
    int 0x10

    pop ax ; ax: number to write, currently unused

    ; write the number at the current cursor position
    call print_number
    ret

; compute the cursor position base on the row and column
; input:
;   bl = column
;   bh = row
;   cl = offset in the cell (0-4)
; output:
;   bl = cursor x
;   bh = cursor y
compute_position:
    ; pos_x = col * 6 + offset (1 for the left border, 5 for the cell width)
    ; pos_y = row * 2 + 1

    mov al, bl
    mov dl, 6
    mul dl              ; AX = col * 6
    add al, cl          ; inside the cell, not centered
    mov bl, al

    mov al, bh
    shl al, 1           ; row * 2
    inc al              ; row * 2 + 1
    mov bh, al

    ret

; print a number
; args:
;   ax = number to print
; destroys:
;   ax, bx, cx, dx
print_number:
    mov cx, 0          ; digit count
    mov bx, 10

    .divide_loop:
    xor dx, dx         ; DX:AX / BX, so clear high word every time
    div bx             ; AX = quotient, DX = remainder
    push dx            ; save digit
    inc cx
    test ax, ax
    jnz .divide_loop

    .print_digits:
    pop dx
    add dl, '0'

    push cx
    mov ah, 0x0E
    mov al, dl
    mov bh, 0x00
    mov bl, 0x07
    int 0x10
    pop cx

    loop .print_digits
    ret


draw_board:
    ; for i in 0..3
    ;  for j in 0..3
    ;   if board[i][j] != 0
    ;     write_number(board[i][j], j, i)
    xor dx, dx              ; dl = row, dh = column

    .row_loop:
    xor dh, dh              ; column = 0

    .col_loop:
    ; offset = (row * 4 + column) * 2
    xor ax, ax
    mov al, dl              ; ax = row
    shl ax, 2               ; ax = row * 4

    xor cx, cx
    mov cl, dh              ; cx = column
    add ax, cx              ; ax = row * 4 + column

    shl ax, 1               ; word offset
    mov si, ax

    mov ax, [board + si]    ; ax = board[row][column]
    test ax, ax
    jz .next_cell

    ; write_number wants:
    ; ax = number
    ; bl = column
    ; bh = row

    mov bl, dh              ; column
    mov bh, dl              ; row
    push dx
    call write_number
    pop dx

    .next_cell:
    inc dh
    cmp dh, 4
    jl .col_loop

    inc dl
    cmp dl, 4
    jl .row_loop

    ret

; returns AX = low 16 bits of BIOS tick counter
get_timer_seed:
    push ds
    mov ax, 0x0040
    mov ds, ax
    mov ax, [0x006C]
    pop ds
    ret

seed_rng:
    call get_timer_seed
    test ax, ax
    jnz .ok
    mov ax, 0xACE1
.ok:
    mov [rng_state], ax
    ret

; returns AX = pseudo-random 16-bit value
rand16:
    mov ax, [rng_state]

    mov dx, ax
    shl dx, 7
    xor ax, dx

    mov dx, ax
    shr dx, 9
    xor ax, dx

    mov dx, ax
    shl dx, 8
    xor ax, dx

    test ax, ax
    jnz .store
    mov ax, 0xACE1        ; avoid zero state

    .store:
    mov [rng_state], ax
    ret

; input:  CX = range, e.g. 4
; output: AX = random number from 0 to CX-1
; destroys DX
rand_range:
    call rand16
    xor dx, dx
    div cx        ; DX = AX % CX
    mov ax, dx
    ret

; waits for key
; output:
;   AL = ASCII character, if any
;   AH = scan code
read_key:
    xor ah, ah
    int 0x16
    ret

grid_header db '+-----+-----+-----+-----+', 0x0D, 0x0A, 0
grid_row    db '|     |     |     |     |', 0x0D, 0x0A, 0

board:
 dw 2, 0, 0, 0
 dw 0, 0, 512, 0
 dw 0, 64, 0, 0
 dw 0, 0, 0, 1024

rng_state dw 0xACE1

times 510 - ($ - $$) db 0
dw 0xAA55
