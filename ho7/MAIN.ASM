; Input, validation, and program entry.
INCLUDE DOSMAC.INC

DATA SEGMENT WORD PUBLIC 'DATA'
    PUBLIC year, month

    msgYear  DB 'Please input year (1900-2099): $'
    msgMonth DB 'Please input month (1-12): $'
    msgError DB 'Invalid input. Please try again.',13,10,'$'
    newline   DB 13,10,'$'

    ; Buffer for DOS INT 21H / AH=0AH:
    ; byte 0: buffer capacity, including final CR
    ; byte 1: actual character count, excluding CR
    ; byte 2 onward: input characters
    inputBuf DB 8,0,8 DUP(0)

    year      DW ?
    month     DW ?
    ; Store both words explicitly for the cross-segment call.
    calendarEntry DW OFFSET PrintCalendar, SEG PrintCalendar
DATA ENDS

STACKSEG SEGMENT STACK

    DW 256 DUP(?)

STACKSEG ENDS

MAINCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:MAINCODE, DS:DATA, SS:STACKSEG

start:
    ; Initialize DS before accessing data.
    MOV AX,DATA
    MOV DS,AX

inputYear:
    PRINT_TEXT msgYear

    CALL ReadNumber
    JC badYear

    CMP AX,1900
    JB badYear

    CMP AX,2099
    JA badYear

    MOV year,AX
    JMP inputMonth

badYear:
    PRINT_TEXT msgError
    JMP inputYear

inputMonth:
    PRINT_TEXT msgMonth

    CALL ReadNumber
    JC badMonth

    CMP AX,1
    JB badMonth

    CMP AX,12
    JA badMonth

    MOV month,AX
    JMP showCalendar

badMonth:
    PRINT_TEXT msgError
    JMP inputMonth

showCalendar:
    ; Pass two WORD arguments on the stack.
    ; Push year first, then month.
    PUSH year
    PUSH month

    ; Intersegment call: return address contains CS and IP.
    CALL DWORD PTR calendarEntry

    ; Return to DOS with exit code 0.
    MOV AX,4C00H
    INT 21H


; ------------------------------------------------------------
; ReadNumber
;
; Read 1..4 decimal digits from the keyboard.
;
; Output:
;   CF = 0: AX contains the number
;   CF = 1: invalid input
;
; Preserves:
;   BX, CX, DX, SI, DI
;
; Conversion:
;   value = value * 10 + digit
; ------------------------------------------------------------

ReadNumber PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Clear previous input length / recall count.
    MOV BYTE PTR inputBuf[1],0

    MOV DX,OFFSET inputBuf
    MOV AH,0AH
    INT 21H

    ; Output CR/LF after input.
    PRINT_TEXT newline

    XOR CX,CX
    MOV CL,inputBuf[1]

    ; Reject empty input and more than four digits.
    CMP CX,0
    JE readBad

    CMP CX,4
    JA readBad

    MOV SI,OFFSET inputBuf+2
    XOR AX,AX
    MOV BX,10

readLoop:
    MOV DL,[SI]

    CMP DL,'0'
    JB readBad

    CMP DL,'9'
    JA readBad

    ; Convert ASCII character to numeric digit.
    SUB DL,'0'
    XOR DH,DH
    MOV DI,DX

    ; DX:AX = AX * 10.
    ; At most four digits, so the result fits in AX.
    MUL BX
    ADD AX,DI

    INC SI
    LOOP readLoop

    CLC
    JMP readDone

readBad:
    STC

readDone:
    ; POP does not modify CF.
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET

ReadNumber ENDP
MAINCODE ENDS

CALCODE SEGMENT PARA PUBLIC 'CODE'
    EXTRN PrintCalendar:FAR
CALCODE ENDS

END start
