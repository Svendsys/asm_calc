.intel_syntax noprefix
.global atoi
.global _start
.global itoa

.section .rodata
# We're creating a 256 byte array where the index 
# corresponds to the operator, and its precedence
# is stored at that index.

# The .org directive sets the assemblers "location counter" in the active section
# .org X means "advance to address X, filling whatever you skip with zero bytes

# 0b000 00000 5 first bits reserved for precedence
# 0b00 0 00000 next 1 bit is a binary-operator flag
# 0b0 0 000000 next 1 bit is a unary-operator flag
# 0b 0 0000000 last bit is flag for right-associative
prec:
    .org    prec + '#'
    .byte   0b10100111
    .org    prec + '&'
    .byte   0b00100100
    .org    prec + '*'           # emits 42 zero bytes
    .byte   0b00100010           # emits one 02 byte
    .org    prec + '+'           # already there, does nothing
    .byte   0b00100001           # emits one 01 byte
    .org    prec + '-'           # emits one zero byte
    .byte   0b01100001           # emits one 01 byte
    .org    prec + '/'           # ....
    .byte   0b00100010
    .org    prec + '^'
    .byte   0b00100010
    .org    prec + 'x'
    .byte   0b00100010
    .org    prec + '|'
    .byte   0b00100011
    .org    prec + '~'
    .byte   0b01000001
    .org    prec + 256

# The padding exists so that we don't have to worry about any out-of-index errors
# all characters have a position in the array, and most are set to 0
mismatch_parens:
    .asciz  "Parenthesis mismatch error\n"
mismatch_parens_len = . - mismatch_parens

unknown_op:
    .asciz  "Unknown operator error\n"
unknown_op_len = . - unknown_op

expected_num:
    .asciz  "Expected number error\n"
expected_num_len = . - expected_num

expected_op:
    .asciz  "Expected operator error\n"
expected_op_len = . - expected_op

.text

# Convert a numeric string into number
# return: rax = number, rbx = num bytes that was parsed from rdi
atoi: # rdi = byte ptr

    push    rbp
    mov     rbp, rsp
    xor     eax, eax
    mov     r8, rdi
    xor     rdi, rdi
    xor     r9, r9      # counter
    xor     r10, r10    # sum
    xor     r11, r11    # invert / negative flag

    mov     al, byte ptr [r8]    # get first byte
    cmp     al, '-'
    jne     .loop
    
    # handle negative
    add     r9, 0x1
    mov     r11, 0x1
    
    .loop:
    mov     dil, [r8 + r9]
    sub     dil, 0x30
    # if it was 0, it will underflow 0xFF - 0x30
    # so if the result is above 0x9 it was either some non-numeric or 0

    cmp     dil, 0x9
    ja      .end

    imul    r10, 0xA
    add     r10, rdi
    add     r9, 0x1
    jmp     .loop

    .end:
    mov     rax, r10    # return register
    cmp     r11, 0x1
    jne .skip_negative
    neg     rax

    .skip_negative:
    pop     rbp
    mov     rbx, r9     # length in bytes that was parsed
    ret


# (rdi: value, rsi: write-buffer)
# (return: rax -> length of resulting string
itoa:
    push    0x0
    xor     r9, r9      # counter
    xor     r10, r10    # negative flag
    cmp     rdi, 0
    jne     .not_zero
    push    '0'
    jmp     .assemble

.not_zero:
    jg      .not_negative
    add     r10, 1
    neg     rdi

.not_negative:
    mov     rax, rdi
    mov     r8, 0xA     # divisor
.loop_itoa:
    xor     rdx, rdx
    # Divide by 10, save the remainder
    div     r8
    add     rdx, 0x30
    push    rdx
    # and keep reducing the quotient until 0
    cmp     rax, 0x0
    jne     .loop_itoa

    cmp     r10, 0
    je .assemble
    push    '-'

.assemble:
    pop     rax
    mov     [rsi + r9], al
    add     r9, 0x1
    cmp     rax, 0x0
    jne     .assemble

    lea     rax, [r9-1]
    ret

# rdi = operator char
# return: rax, 0 if no operator else precedence
get_prec:
    lea     rsi, [rip + prec]
    mov     al, [rsi + rdi]
    and     al, 0x1F        # ignore the three most significant bits
    ret

is_right_assoc:
    lea     rsi, [rip + prec]
    mov     al, [rsi + rdi]
    shr     al, 0x7         # look only at the most significant bit
    ret

is_unary_op:
    cmp     rdi, 0x7F
    ja      .not_unary
    cmp     rdi, 0x20
    jl      .not_unary
    lea     rsi, [rip + prec]
    mov     al, [rsi + rdi]
    and     al, 0x40
    ret

.not_unary:
    xor     eax, eax
    ret

is_binary_op:
    lea     rsi, [rip + prec]
    mov     al, [rsi + rdi]
    and     al, 0x20
    ret

# rdi = operator char
# rsi = lhs
# rdx = rhs
# return, rax = result
apply_op:
    cmp     rdi, '*'
    je      .mul
    cmp     rdi, 'x'
    je      .mul
    cmp     rdi, '/'
    je      .div
    cmp     rdi, '+'
    je      .add
    cmp     rdi, '-'
    je      .sub
    cmp     rdi, '#'
    je      .exp
    cmp     rdi, '&'
    je      .and
    cmp     rdi, '|'
    je      .or
    cmp     rdi, '^'
    je      .xor
    cmp     rdi, '~'
    je      .not
    jmp     .noop

.and:
    mov     rax, rsi
    and     rax, rdx
    ret
.or:
    mov     rax, rsi
    or      rax, rdx
    ret
.xor:
    mov     rax, rsi
    xor     rax, rdx
    ret

.mul:
    mov     rax, rsi
    imul    rax, rdx
    ret
.div:
    mov     rax, rsi
    mov     rbx, rdx
    cqo
    idiv    rbx
    ret
.add:
    lea     rax, [rsi + rdx]
    ret
.sub:
    mov     rax, rsi
    sub     rax, rdx
    ret
.exp:
    mov     eax, 1
1:  test    rdx, rdx
    jz      2f
    imul    rax, rsi
    dec     rdx
    jmp     1b
2:  ret

.not:
    mov     rax, rdx
    not     rax
    ret
.noop:
    ud2


#########################  Precedence climbing functions  #########################
#
# gets the next token in the expression, and if the token is an expression inside parentheses
# resolves the entire expression and handles the parenthesis
#
# pseudocode:
#
#   parse_primary():
#       if peek() == '(':
#           next() // consume '('
#
#           expr = parse_expr(0)
#
#           if peek() != ')':
#               error("Expected closing parenthesis")
#           
#           next() // consume ')'
#           return expr
#
#       return next()
#
parse_primary:
    call    peek_is_open_paren
    cmp     rax, 0x0
    je      .parse_return
    call    next_op
    xor     rdi, rdi
    call    parse_expr
    push    rax
    call    next_op 
    cmp     rax, ')'
    jne     .parse_error
    pop     rax
    ret

.parse_error:
   lea      rdi, [rip + mismatch_parens]
   mov      rsi, mismatch_parens_len
   call     print_error
   mov      rdi, 0x1
   jmp      exit

.parse_return:
    call    peek_op
    mov     rdi, rax
    call    is_unary_op
    cmp     rax, 0
    jne      .is_unary 
    call    next_num
    ret

.is_unary:
    call    next_op
    ret
    
# rdi = minimum precedence that this operator needs to win
#
# pseudocode:
#
#   parse_expr(min_prec):
#
#       lhs = parse_primary()
#
#       loop:
#           op = peek()
#           
#           if op.precedence < min_prec:
#               return lhs
#
#           next() // consume operator
#
#           if op is right-associative:
#               next_min_prec = op.precedence
#           else:
#               next_min_prec = op.precedence + 1
#           
#           rhs = parse_expr(next_min_prec)
#
#           lhs = op.perform(lhs, rhs)
#
parse_expr:
    push    rbp
    mov     rbp, rdi        # min_prec
    sub     rsp, 24
    
    call    parse_primary
    mov     [rsp+16], rax   # lhs or a unary operator

.parse_ex_loop:
    mov     rdi, [rsp+16]
    call    is_unary_op     # We expect a number, so if it's a unary operator then apply it
    cmp     rax, 0
    je      .binary

.unary:
    mov     rax, [rsp+16]
    mov     [rsp+8], rax                # operator
    mov     qword ptr [rsp+16], 0x0     # lhs
    call    exit_if_illegal_op
    mov     [rsp], rax                  # op.prec
    jmp     .assoc

.binary:
    call    peek_op
    cmp     rax, 0
    je      .return_lhs
    cmp     rax, ')'
    je      .return_lhs
    mov     rdi, rax
    mov     [rsp+8], rax
    call    exit_if_illegal_op 
    mov     [rsp], rax
    cmp     rax, rbp
    jl      .return_lhs
    call    next_op  

.assoc:
    mov     rdi, [rsp+8]
    call    is_right_assoc
    mov     rdi, [rsp]      # op.prec
    cmp     al, 0x0
    jne     .right_assoc
    add     rdi, 0x1        # add one to next_min_prec
    
.right_assoc:
    call    parse_expr
    mov     rdx, rax             # rhs
    mov     rdi, [rsp+8]         # operator
    mov     rsi, [rsp+16]        # lhs 
    call    apply_op
    mov     [rsp+16], rax        # lhs 
    jmp     .parse_ex_loop

.return_lhs:
    mov     rax, [rsp+16]
    add     rsp, 24
    pop     rbp
    ret

.expected_num:
    lea      rdi, [rip + expected_num]
    mov      rsi, expected_num_len
    call     print_error
    mov      rdi, 0x1
    jmp      exit

.expected_op:
    lea     rdi, [rip + expected_op]
    mov     rsi, expected_op_len
    call    print_error
    mov     rdi, 0x1
    jmp     exit


exit_if_illegal_op:
    call    get_prec
    cmp     rax, 0x0
    je      .illegal_op
    ret

.illegal_op:
    lea      rdi, [rip + unknown_op]
    mov      rsi, unknown_op_len
    call     print_error
    mov      rdi, 0x1
    jmp      exit     

peek_is_open_paren:
    push    r13
    push    r12
    call    next
    pop     r12
    pop     r13
    cmp     byte ptr [rax], '('
    jne     .false
    mov     eax, 0x1
    ret

.false:
    xor     eax, eax
    ret

next_op:
    call    next
    add     r12, 0x1
    cmp     rax, 0x0
    je      .end_of_ops
    movzx   rax, byte ptr [rax]
.end_of_ops:
    ret    

next_num:
    call    next
    mov     rdi, rax
    call    atoi
    add     r12, rbx
    ret

peek_op:
    push    r13
    push    r12
    call    next_op
    pop     r12
    pop     r13
    ret

peek_num:
    push    r13
    push    r12
    call    next_num
    pop     r12
    pop     r13
    ret

# Get the next token in the expression, and move the head pointer to the next byte
# This can be either a number or an operator
#
#   argc (value)    r15
#   argv (ptr)      r14
#   arg_index       r13
#   arg_head        r12
#
#   next token      rax
next:
    # First see if there are more bytes in the current arg
    # If we find a null byte, we move to next arg
    # And only when we're at the null byte in the last arg return null
    lea     rbx, [r14 + r13 * 0x8]
    mov     rbx, [rbx]
    lea     rbx, [rbx + r12]
    movzx   eax, byte ptr [rbx]
    cmp     al, 0x0
    jne     .non_null
    lea     rdi, [r15 - 0x2] # adjust for argv[0] and zero-index
    cmp     r13b, dil
    jne     .next_arg
    ret

.next_arg:
    add     r13, 0x1
    cmp     r13, r15
    je      .ret_null
    xor     r12, r12
    jmp     next

.ret_null:
    mov     rax, 0x0
    ret

.non_null:
    cmp     al, 0x20    # space
    jle     .next_iter        # ignoring all special characters
    mov     rax, rbx
    ret

.next_iter:
    add     r12, 0x1
    jmp     next

# Get the next token in the expression without moving the head pointer
peek:
    push    r13
    push    r12
    call    next
    pop     r12
    pop     r13
    ret

#########################  /Precedence climbing functions  #########################

print_error:
    mov     rdx, rsi # number of bytes
    mov     rsi, rdi # ptr to str buffer
    mov     rdi, 0x2 # stderr
    mov     rax, 0x1 # write
    syscall
    ret

print:
    mov     rdx, rsi
    mov     rsi, rdi
    mov     rdi, 0x1 # stdout
    mov     rax, 0x1
    syscall
    ret
    
exit:
    mov     rax, 0xE7 # exit group
    syscall

_start:
    # We're going to use the precedence climbing to perform these calculations
    # We're going to be treating argv as one continuous byte array
   
    mov     r15, [rsp]      # argc
    lea     r14, [rsp+16]   # argv
    xor     r13, r13        # arg index
    xor     r12, r12        # arg head

    xor     rdi, rdi
    call    parse_expr
    mov     rdi, rax        # the result, numeric
    sub     rsp, 0x20       # allocate 20 bytes for itoa to write to
    mov     rsi, rsp        
    call    itoa

    # prepare args for print
    mov     rsi, rax
    lea     rdi, [rsp]
    call    print
    
    add     rsp, 0x20
    mov     rdi, 0
    call    exit
