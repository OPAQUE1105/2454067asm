; Leap years, month lengths, and the weekday of the first day.
DATA SEGMENT WORD PUBLIC 'DATA'
    EXTRN year:WORD, month:WORD

    ; February is adjusted separately for leap years.
    daysTable DB 31,28,31,30,31,30,31,31,30,31,30,31
DATA ENDS

CALCODE SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CALCODE, DS:DATA
    PUBLIC GetFirstWeekday, GetMonthDays

IsLeapYear PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX

    ; DIV changes AX and DX, so save the year in CX.
    MOV CX,AX

    ; Test divisibility by 400.
    XOR DX,DX
    MOV BX,400
    DIV BX
    CMP DX,0
    JE leapYes

    ; Test divisibility by 100.
    MOV AX,CX
    XOR DX,DX
    MOV BX,100
    DIV BX
    CMP DX,0
    JE leapNo

    ; Test divisibility by 4.
    MOV AX,CX
    XOR DX,DX
    MOV BX,4
    DIV BX
    CMP DX,0
    JE leapYes

leapNo:
    XOR AX,AX
    JMP leapDone

leapYes:
    MOV AX,1

leapDone:
    POP DX
    POP CX
    POP BX
    RET

IsLeapYear ENDP


; ------------------------------------------------------------
; GetMonthDays
;
; Input:
;   BX = month (1..12)
;   year is read from the data segment
;
; Output:
;   AX = days in this month
;
; Preserves:
;   BX and all other general registers except AX
; ------------------------------------------------------------

GetMonthDays PROC NEAR
    PUSH BX

    ; Convert month 1..12 to index 0..11.
    DEC BX

    XOR AX,AX
    MOV AL,daysTable[BX]

    ; Index 1 means February.
    CMP BX,1
    JNE daysDone

    MOV AX,year
    CALL IsLeapYear

    ; Common year: 28 + 0
    ; Leap year:   28 + 1
    ADD AX,28

daysDone:
    POP BX
    RET

GetMonthDays ENDP


; ------------------------------------------------------------
; GetFirstWeekday
;
; Input:
;   year and month from the data segment
;
; Output:
;   AX = weekday of the first day
;        0=Sunday, 1=Monday, ..., 6=Saturday
;
; Base date:
;   1900-01-01 was Monday.
;
; A common year shifts weekday by 1.
; A leap year shifts weekday by 2.
; ------------------------------------------------------------

GetFirstWeekday PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; SI stores the current weekday.
    MOV SI,1
    MOV CX,1900

yearLoop:
    CMP CX,year
    JAE previousMonths

    MOV AX,CX
    CALL IsLeapYear

    ; AX becomes 1 for common year or 2 for leap year.
    INC AX
    ADD SI,AX

    ; SI <= 8 here, so one subtraction is sufficient.
    CMP SI,7
    JB yearNext
    SUB SI,7

yearNext:
    INC CX
    JMP yearLoop

previousMonths:
    MOV BX,1

monthLoop:
    CMP BX,month
    JAE weekdayDone

    CALL GetMonthDays

    ; weekday = (weekday + month length) MOD 7
    ADD AX,SI
    XOR DX,DX
    MOV SI,7
    DIV SI
    MOV SI,DX

    INC BX
    JMP monthLoop

weekdayDone:
    MOV AX,SI

    POP SI
    POP DX
    POP CX
    POP BX
    RET

GetFirstWeekday ENDP
CALCODE ENDS

END
