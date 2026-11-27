.MODEL SMALL
.STACK 200H

GROUPS EQU 6
RADIX  EQU 10000

.DATA
    prompt   DB 'Enter n (1-100):',13,10,'$'
    invalid  DB 'Invalid input!',13,10,'$'
    newline  DB 13,10,'$'
    input    DB 8,0,8 DUP(0)
    previous DW GROUPS DUP(0)
    current  DW 1,(GROUPS-1) DUP(0)

.CODE
MAIN PROC
    MOV AX,@DATA
    MOV DS,AX
    LEA DX,prompt
    MOV AH,09H
    INT 21H
    CALL READ_N
    JC INVALID_INPUT

    MOV CX,AX
    CALL FIB

    MOV SI,2*(GROUPS-1)
FIND_TOP:
    CMP current[SI],0
    JNE PRINT_TOP
    SUB SI,2
    JNZ FIND_TOP
PRINT_TOP:
    MOV AX,current[SI]
    MOV CX,1
    CALL PRINT_GROUP
PRINT_REST:
    CMP SI,0
    JE PRINT_NEWLINE
    SUB SI,2
    MOV AX,current[SI]
    MOV CX,4
    CALL PRINT_GROUP
    JMP PRINT_REST
PRINT_NEWLINE:
    LEA DX,newline
    MOV AH,09H
    INT 21H
    MOV AX,4C00H
    INT 21H
INVALID_INPUT:
    LEA DX,invalid
    MOV AH,09H
    INT 21H
    MOV AX,4C01H
    INT 21H
MAIN ENDP

; Read n into AX. CF is set for invalid input.
READ_N PROC NEAR
    LEA DX,input
    MOV AH,0AH
    INT 21H
    LEA DX,newline
    MOV AH,09H
    INT 21H

    XOR CX,CX
    MOV CL,input[1]
    JCXZ BAD_NUMBER
    CMP CX,3
    JA BAD_NUMBER
    LEA SI,input[2]
    XOR AX,AX
    MOV BX,10
READ_DIGIT:
    MOV DL,[SI]
    SUB DL,'0'
    CMP DL,9
    JA BAD_NUMBER
    MOV DH,0
    MOV DI,DX
    MUL BX
    ADD AX,DI
    INC SI
    LOOP READ_DIGIT
    CMP AX,1
    JB BAD_NUMBER
    CMP AX,100
    JA BAD_NUMBER
    CLC
    RET
BAD_NUMBER:
    STC
    RET
READ_N ENDP

; CX = n. At return previous = F(n-1) and current = F(n).
; The base pair (0, 1) is initialized in the data segment.
FIB PROC NEAR
    PUSH CX
    CMP CX,1
    JE FIB_RETURN
    DEC CX
    CALL FIB

    XOR SI,SI
    XOR DX,DX
    MOV CX,GROUPS
ADD_GROUP:
    MOV BX,current[SI]
    MOV AX,previous[SI]
    ADD AX,BX
    ADD AX,DX
    XOR DX,DX
    CMP AX,RADIX
    JB STORE_GROUP
    SUB AX,RADIX
    INC DX
STORE_GROUP:
    MOV previous[SI],BX
    MOV current[SI],AX
    ADD SI,2
    LOOP ADD_GROUP
FIB_RETURN:
    POP CX
    RET
FIB ENDP

; Print AX in decimal, padding to at least CX digits. Preserves SI.
PRINT_GROUP PROC NEAR
    MOV BX,10
    XOR DI,DI
DIVIDE_DIGIT:
    XOR DX,DX
    DIV BX
    PUSH DX
    INC DI
    CMP AX,0
    JNE DIVIDE_DIGIT
    CMP DI,CX
    JB DIVIDE_DIGIT

    MOV CX,DI
OUTPUT_DIGIT:
    POP DX
    ADD DL,'0'
    MOV AH,02H
    INT 21H
    LOOP OUTPUT_DIGIT
    RET
PRINT_GROUP ENDP

END MAIN
