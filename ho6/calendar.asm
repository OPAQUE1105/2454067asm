; ============================================================
; CALENDAR.ASM
; Target: 8086 / DOS / MASM or TASM
;
; Functions:
;   1. Read year (1900..2099) and month (1..12).
;   2. Calculate the weekday of the first day.
;   3. Print the monthly calendar.
;
; Parameter passing:
;   Registers : IsLeapYear, PrintUnsigned, PrintDate
;   Data      : GetFirstWeekday, GetMonthDays
;   Stack     : PrintCalendar
;
; Two code segments:
;   MAINCODE  : input and program entry
;   CALCODE   : calculation and output
; ============================================================

DATA SEGMENT

    msgYear  DB 'Please input year (1900-2099): $'
    msgMonth DB 'Please input month (1-12): $'
    msgError DB 'Invalid input. Please try again.',13,10,'$'

    weekTitle DB 'Su Mo Tu We Th Fr Sa',13,10,'$'
    newline   DB 13,10,'$'

    ; Buffer for DOS INT 21H / AH=0AH:
    ; byte 0: buffer capacity, including final CR
    ; byte 1: actual character count, excluding CR
    ; byte 2 onward: input characters
    inputBuf DB 8,0,8 DUP(0)

    year      DW ?
    month     DW ?
    firstWeek DW ?
    monthDays DW ?
    column    DW ?
    day       DW ?

    ; February is adjusted separately for leap years.
    daysTable DB 31,28,31,30,31,30,31,31,30,31,30,31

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


STACKSEG SEGMENT STACK

    DW 256 DUP(?)

STACKSEG ENDS


; ============================================================
; Main code segment
; ============================================================

MAINCODE SEGMENT

    ASSUME CS:MAINCODE, DS:DATA, SS:STACKSEG

start:
    ; Initialize DS before accessing data.
    MOV AX,DATA
    MOV DS,AX

inputYear:
    MOV DX,OFFSET msgYear
    MOV AH,09H
    INT 21H

    CALL ReadNumber
    JC badYear

    CMP AX,1900
    JB badYear

    CMP AX,2099
    JA badYear

    MOV year,AX
    JMP inputMonth

badYear:
    MOV DX,OFFSET msgError
    MOV AH,09H
    INT 21H
    JMP inputYear

inputMonth:
    MOV DX,OFFSET msgMonth
    MOV AH,09H
    INT 21H

    CALL ReadNumber
    JC badMonth

    CMP AX,1
    JB badMonth

    CMP AX,12
    JA badMonth

    MOV month,AX
    JMP showCalendar

badMonth:
    MOV DX,OFFSET msgError
    MOV AH,09H
    INT 21H
    JMP inputMonth

showCalendar:
    ; Pass two WORD arguments on the stack.
    ; Push year first, then month.
    PUSH year
    PUSH month

    ; Intersegment call: return address contains CS and IP.
    CALL FAR PTR PrintCalendar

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
    MOV DX,OFFSET newline
    MOV AH,09H
    INT 21H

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


; ============================================================
; Calendar code segment
; ============================================================

CALCODE SEGMENT

    ASSUME CS:CALCODE, DS:DATA


; ------------------------------------------------------------
; IsLeapYear
;
; Input:
;   AX = year
;
; Output:
;   AX = 1: leap year
;   AX = 0: common year
;
; Rule:
;   divisible by 400
;   OR divisible by 4 but not divisible by 100
;
; Preserves:
;   BX, CX, DX
; ------------------------------------------------------------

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


; ------------------------------------------------------------
; PutChar
;
; Input:
;   DL = character
;
; Preserves:
;   General-purpose registers
; ------------------------------------------------------------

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
;   CALL FAR PTR PrintCalendar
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
    MOV DX,OFFSET newline
    CALL PrintString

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

    MOV DX,OFFSET newline
    CALL PrintString

    ; Print weekday heading.
    MOV DX,OFFSET weekTitle
    CALL PrintString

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

    MOV DX,OFFSET newline
    CALL PrintString

    MOV column,0

nextDay:
    INC day

    MOV AX,day
    CMP AX,monthDays
    JBE calendarLoop

    ; End the final partial row.
    CMP column,0
    JE calendarDone

    MOV DX,OFFSET newline
    CALL PrintString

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

END start