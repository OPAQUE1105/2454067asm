; Print a dollar-terminated string in DATA. Preserve AX and DX.
PRINT_TEXT MACRO message
    PUSH AX
    PUSH DX
    MOV DX,OFFSET message
    MOV AH,09H
    INT 21H
    POP DX
    POP AX
ENDM
