; Calendar layout and output.
INCLUDE DOSMAC.INC

DATA SEGMENT WORD PUBLIC 'DATA'
    EXTRN year:WORD, month:WORD

    weekTitle DB 'Su Mo Tu We Th Fr Sa',13,10,'$'
    newline   DB 13,10,'$'
    firstWeek DW ?
    monthDays DW ?
    column    DW ?
    day       DW ?
    jan  DB 'January$'
    feb  DB 'February$'
    mar  DB 'March$'
    apr  DB 'April$'
    may  DB 'May$'
    jun  DB 'June$'
    jul  DB 'July$'
    aug  DB 'August$'
    sep  DB 'September$'
    oct  DB 'October$'
    nov  DB 'November$'
    decm DB 'December$'

    ; Each table entry occupies two bytes.
    monthNames DW OFFSET jan, OFFSET feb, OFFSET mar
               DW OFFSET apr, OFFSET may, OFFSET jun
               DW OFFSET jul, OFFSET aug, OFFSET sep
               DW OFFSET oct, OFFSET nov, OFFSET decm
DATA ENDS

CALCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CALCODE, DS:DATA
    EXTRN GetFirstWeekday:NEAR, GetMonthDays:NEAR
    PUBLIC PrintCalendar

PutChar PROC NEAR
    PUSH AX
    PUSH DX

    MOV AH,02H
    INT 21H

    POP DX
    POP AX
    RET

PutChar ENDP


; ------------------------------------------------------------
; PrintString
;
; Input:
;   DS:DX points to a '$'-terminated string.
;
; Preserves:
;   General-purpose registers
; ------------------------------------------------------------

PrintString PROC NEAR
    PUSH AX
    PUSH DX

    MOV AH,09H
    INT 21H

    POP DX
    POP AX
    RET

PrintString ENDP


; ------------------------------------------------------------
; PrintUnsigned
;
; Input:
;   AX = unsigned integer
;
; Repeatedly divide by 10.
; Push remainders, then pop and print in reverse order.
;
; Preserves:
;   General-purpose registers
; ------------------------------------------------------------

PrintUnsigned PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX,CX
    MOV BX,10

divideLoop:
    XOR DX,DX
    DIV BX

    ; DX = last decimal digit
    PUSH DX
    INC CX

    CMP AX,0
    JNE divideLoop

digitLoop:
    POP DX
    ADD DL,'0'
    CALL PutChar
    LOOP digitLoop

    POP DX
    POP CX
    POP BX
    POP AX
    RET

PrintUnsigned ENDP


; ------------------------------------------------------------
; PrintDate
;
; Input:
;   AX = day (1..31)
;
; Print exactly three characters:
;   day 1  -> " 1 "
;   day 12 -> "12 "
;
; Preserves:
;   General-purpose registers
; ------------------------------------------------------------

PrintDate PROC NEAR
    PUSH DX

    CMP AX,10
    JAE printDateNumber

    MOV DL,' '
    CALL PutChar

printDateNumber:
    CALL PrintUnsigned

    MOV DL,' '
    CALL PutChar

    POP DX
    RET

PrintDate ENDP


; ------------------------------------------------------------
; PrintCalendar
;
; FAR procedure, called from MAINCODE.
;
; Caller:
;   PUSH year
;   PUSH month
;   CALL DWORD PTR calendarEntry
;
; Stack after PUSH BP / MOV BP,SP:
;
;   [BP+8] = year
;   [BP+6] = month
;   [BP+4] = return CS
;   [BP+2] = return IP
;   [BP]   = saved BP
;
; RETF 4 returns and removes the two WORD arguments.
; ------------------------------------------------------------

PrintCalendar PROC FAR
    PUSH BP
    MOV BP,SP

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; Read arguments through SS:BP.
    MOV AX,[BP+6]
    MOV month,AX

    MOV AX,[BP+8]
    MOV year,AX

    CALL GetFirstWeekday
    MOV firstWeek,AX

    MOV BX,month
    CALL GetMonthDays
    MOV monthDays,AX

    ; Print a blank line.
    PRINT_TEXT newline

    ; Print year.
    MOV AX,year
    CALL PrintUnsigned

    MOV DL,' '
    CALL PutChar
    CALL PutChar

    ; Table index = (month - 1) * 2.
    MOV BX,month
    DEC BX
    SHL BX,1

    MOV DX,monthNames[BX]
    CALL PrintString

    PRINT_TEXT newline

    ; Print weekday heading.
    PRINT_TEXT weekTitle

    ; Print one three-space cell per leading weekday.
    MOV CX,firstWeek
    JCXZ spacesDone

spaceLoop:
    MOV DL,' '
    CALL PutChar
    CALL PutChar
    CALL PutChar
    LOOP spaceLoop

spacesDone:
    MOV AX,firstWeek
    MOV column,AX
    MOV day,1

calendarLoop:
    MOV AX,day
    CALL PrintDate

    INC column

    ; Seven cells complete one row.
    CMP column,7
    JNE nextDay

    PRINT_TEXT newline

    MOV column,0

nextDay:
    INC day

    MOV AX,day
    CMP AX,monthDays
    JBE calendarLoop

    ; End the final partial row.
    CMP column,0
    JE calendarDone

    PRINT_TEXT newline

calendarDone:
    POP DX
    POP CX
    POP BX
    POP AX

    POP BP

    ; FAR return, discard 4 bytes of arguments.
    RETF 4

PrintCalendar ENDP
CALCODE ENDS

END
