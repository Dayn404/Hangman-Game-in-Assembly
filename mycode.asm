            

.MODEL SMALL
.STACK 100H

.DATA

; =====================================================
; FEATURE 1: DIFFICULTY SELECTION
; =====================================================

welcome_msg DB "====HANGMAN GAME====$"
select_text DB "Select Difficulty:$"

difficulty_options DB '1','2','3'

option1 DB "1.Easy$"
option2 DB "2.Medium$"
option3 DB "3.Hard$"

enter_text DB "Enter choice:$"
invalid_text DB "The selection is invalid! Try again$"

difficulty DB 0


; =====================================================
; FEATURE 2: RANDOM WORD SELECTION
; =====================================================

; EASY: Each word occupies 5 bytes

easy_words DB 'CAT  ','DOG  ','APPLE'
easy_lengths DB 3,3,5

; MEDIUM: Each word occupies 6 bytes

medium_words DB 'BRIDGE','PLANET','ORANGE'
medium_lengths DB 6,6,6

; HARD: Each word occupies 8 bytes

hard_words DB 'COMPUTER','ELEPHANT','KEYBOARD'
hard_lengths DB 8,8,8

secret_word DB 8 DUP(?)
word_len DB 0

selected_msg DB 0DH,0AH,"A secret word has been selected!$"


; =====================================================
; FEATURE 3: LETTER GUESSING
; =====================================================

input_buf DB 10,0,10 DUP(?)

current_guess DB ?

msg_guess DB 0DH,0AH,"Enter one letter (A-Z): $"

msg_invalid_letter DB 0DH,0AH
                   DB "Invalid input! Enter exactly one letter.$"

msg_hidden DB 0DH,0AH,"Word: $"

msg_correct DB 0DH,0AH,"Correct guess!$"
msg_wrong DB 0DH,0AH,"Wrong guess!$" 


; =====================================================
; FEATURE 4: DUPLICATE GUESS DETECTION
; =====================================================

; 26 elements represent A-Z
; 0 = Not guessed
; 1 = Already guessed

guessed DB 26 DUP(0)

msg_repeated DB 0DH,0AH
             DB "You already guessed this letter!$"


; =====================================================
; FEATURE 5: WIN / LOSS DETECTION
; =====================================================

wrong_count DB 0
max_attempts DB 6

msg_attempts DB 0DH,0AH,"Wrong attempts: $"

msg_win DB 0DH,0AH
        DB "Congratulations! You won!$"

msg_lose DB 0DH,0AH
         DB "Game over! You lost!$"

msg_answer DB 0DH,0AH
           DB "The correct word was: $" 
           
           
; Hangman drawing stages

stage0 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB '     |',0DH,0AH
       DB '     |',0DH,0AH
       DB '     |',0DH,0AH
       DB '=========$'

stage1 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB '     |',0DH,0AH
       DB '     |',0DH,0AH
       DB '=========$'

stage2 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB ' |   |',0DH,0AH
       DB '     |',0DH,0AH
       DB '=========$'

stage3 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB '/|   |',0DH,0AH
       DB '     |',0DH,0AH
       DB '=========$'

stage4 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB '/|\  |',0DH,0AH
       DB '     |',0DH,0AH
       DB '=========$'

stage5 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB '/|\  |',0DH,0AH
       DB '/    |',0DH,0AH
       DB '=========$'

stage6 DB 0DH,0AH,' +---+',0DH,0AH
       DB ' |   |',0DH,0AH
       DB ' O   |',0DH,0AH
       DB '/|\  |',0DH,0AH
       DB '/ \  |',0DH,0AH
       DB '=========$'




; =====================================================
; FEATURE 6: SCORE AND REPLAY
; =====================================================

correct_count DB 0

msg_score DB 0DH,0AH,"Correct guesses: $"
msg_wrong_score DB 0DH,0AH,"Incorrect guesses: $"

msg_replay DB 0DH,0AH,"Play again? (Y/N) or show replay? (R): $"

msg_invalid_replay DB 0DH,0AH
                   DB "Invalid choice! Enter Y, N or R.$"

msg_goodbye DB 0DH,0AH
            DB "Thank you for playing!$"
            
total_moves DW 0
word_states DB 256 DUP(?)
word_states_idx DW 0
guesses DB 26 DUP(?)
guess_results DB 26 DUP(?)

msg_current_move_showing DB "Move: $"
msg_your_guess_was DB "Your guess was: $"
msg_the_guess_was_correct DB "The guess was correct!$"
msg_the_guess_was_wrong DB "The guess was wrong$"
msg_wordd DB "word: $" 


.CODE

MAIN PROC

    ; Initialize data segment

    MOV AX,@DATA
    MOV DS,AX
    MOV ES,AX


; =====================================================
; FEATURE 1: DIFFICULTY SELECTION
; =====================================================

START_GAME:

    MOV DL,0DH        ; new Line
    MOV AH,2
    INT 21H
    MOV DL,0AH        
    MOV AH,2
    INT 21H
    
    
    LEA DX,welcome_msg
    MOV AH,9
    INT 21H

    ; Move to next line

    MOV DL,0DH
    MOV AH,2
    INT 21H

    MOV DL,0AH
    MOV AH,2
    INT 21H

    LEA DX,select_text
    MOV AH,9
    INT 21H 
    
    MOV DL,0DH
    MOV AH,2
    INT 21H

    MOV DL,0AH
    MOV AH,2
    INT 21H

    CALL view_options_take_input
    CALL check_validity_of_input


; =====================================================
; FEATURE 2: RANDOM WORD SELECTION
; =====================================================

WORD_SELECTION:

    CALL select_random_word

    LEA DX,selected_msg
    MOV AH,9
    INT 21H


; =====================================================
; INITIALIZE GAME VARIABLES
; =====================================================

    MOV wrong_count,0
    MOV correct_count,0
    
    MOV total_moves, 0
    MOV word_states_idx, 0

    LEA DI,guessed

    MOV CX,26
    MOV AL,0

    REP STOSB


; =====================================================
; MAIN GAME LOOP
; =====================================================

CALL clear_screen

GAME_LOOP:

    CALL display_word

    CALL draw_hangman

    CALL display_attempts


; =====================================================
; FEATURE 5: CHECK WIN CONDITION
; =====================================================

    CALL check_win

    CMP AL,1
    JE PLAYER_WINS

    MOV AL,wrong_count

    CMP AL,max_attempts
    JAE PLAYER_LOSES


; =====================================================
; FEATURE 3: LETTER GUESSING
; =====================================================

    CALL read_guess


; =====================================================
; FEATURE 4: DUPLICATE GUESS DETECTION
; =====================================================

    CALL check_duplicate

    CMP AL,1
    JE REPEATED_GUESS

    JMP PROCESS_GUESS


REPEATED_GUESS:

    CALL clear_screen

    LEA DX,msg_repeated
    MOV AH,9
    INT 21H

    JMP GAME_LOOP


; =====================================================
; FEATURE 3: CHECK GUESSED LETTER
; =====================================================

PROCESS_GUESS:
     
    CALL record_word_state 

    CALL check_guess

    CMP AL,1
    JE CORRECT_GUESS

    ; Incorrect guess
    
    CALL put_wrong_guess_into_guess_results
    CALL increase_total_moves

    INC wrong_count
       
    CALL clear_screen   
    LEA DX,msg_wrong
    MOV AH,9
    INT 21H

    JMP GAME_LOOP


CORRECT_GUESS:

    CALL put_correct_guess_into_guess_results
    CALL increase_total_moves

    INC correct_count
    
    CALL clear_screen

    LEA DX,msg_correct
    MOV AH,9
    INT 21H

    JMP GAME_LOOP


; =====================================================
; FEATURE 5: WIN CONDITION
; =====================================================

PLAYER_WINS:

    LEA DX,msg_win
    MOV AH,9
    INT 21H

    JMP DISPLAY_FINAL_SCORE


; =====================================================
; FEATURE 5: LOSS CONDITION
; =====================================================

PLAYER_LOSES:

    LEA DX,msg_lose
    MOV AH,9
    INT 21H

    LEA DX,msg_answer
    MOV AH,9
    INT 21H

    CALL display_answer


; =====================================================
; FEATURE 6: SCORE
; =====================================================

DISPLAY_FINAL_SCORE:

    CALL display_score


; =====================================================
; FEATURE 6: REPLAY
; =====================================================

REPLAY_SECTION:

    LEA DX,msg_replay
    MOV AH,9
    INT 21H

    CALL read_line

    CMP input_buf+1,1
    JNE INVALID_REPLAY

    MOV AL,input_buf+2

    CMP AL,'Y'
    JE START_GAME

    CMP AL,'y'
    JE START_GAME

    CMP AL,'N'
    JE EXIT_GAME

    CMP AL,'n'
    JE EXIT_GAME
    
    CMP AL, 'R'
    JE SHOW_REPLAY_OPTION
    
    CMP AL, 'r'
    JE SHOW_REPLAY_OPTION


INVALID_REPLAY:

    LEA DX,msg_invalid_replay
    MOV AH,9
    INT 21H

    JMP REPLAY_SECTION
    
SHOW_REPLAY_OPTION:
    CALL show_replay
    JMP START_GAME


EXIT_GAME:

    LEA DX,msg_goodbye
    MOV AH,9
    INT 21H

    MOV AH,4CH
    INT 21H

MAIN ENDP


; =====================================================
; FEATURE 1: VIEW OPTIONS AND TAKE INPUT               
; ===================================================== 

clear_screen PROC
    PUSH AX
    PUSH DX
    MOV AX, 0003H
    INT 10H
    
    
    LEA DX,welcome_msg
    MOV AH,9
    INT 21H

    ; Move to next line

    MOV DL,0DH
    MOV AH,2
    INT 21H

    MOV DL,0AH
    MOV AH,2
    INT 21H
    
    POP DX          
    POP AX
    RET
clear_screen ENDP
    


view_options_take_input PROC

    ; Display difficulty options

    LEA DX,option1
    MOV AH,9
    INT 21H

    MOV DL,0DH
    MOV AH,2
    INT 21H
    MOV DL,0AH
    MOV AH,2
    INT 21H

    LEA DX,option2
    MOV AH,9
    INT 21H

    MOV DL,0DH
    MOV AH,2
    INT 21H
    MOV DL,0AH
    MOV AH,2
    INT 21H

    LEA DX,option3
    MOV AH,9
    INT 21H

    MOV DL,0DH
    MOV AH,2
    INT 21H
    MOV DL,0AH
    MOV AH,2
    INT 21H

    ; Take one character as input

    LEA DX,enter_text
    MOV AH,9
    INT 21H

    MOV DL,0DH
    MOV AH,2
    INT 21H
    MOV DL,0AH
    MOV AH,2
    INT 21H

    MOV AH,1
    INT 21H

    RET

view_options_take_input ENDP


; =====================================================
; FEATURE 1: CHECK VALIDITY OF INPUT
; =====================================================

check_validity_of_input PROC

    LEA SI,difficulty_options
    MOV CX,3
    MOV BX,0

CHECK:

    CMP AL,[SI]
    JE VALID_OPTION

    INC SI
    INC BX

    LOOP CHECK

    ; Invalid selection

    MOV DL,0DH
    MOV AH,2
    INT 21H
    MOV DL,0AH
    MOV AH,2
    INT 21H

    LEA DX,invalid_text
    MOV AH,9
    INT 21H

    CALL view_options_take_input

    JMP check_validity_of_input


VALID_OPTION:

    MOV difficulty,BL
    INC difficulty

    RET

check_validity_of_input ENDP


; =====================================================
; COMMON PROCEDURE: READ BUFFERED INPUT
; =====================================================

read_line PROC

    LEA DX,input_buf

    MOV AH,0AH
    INT 21H

    RET

read_line ENDP


; =====================================================
; FEATURE 2: SELECT RANDOM WORD
; =====================================================

select_random_word PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Select the correct word array

    CMP difficulty,1
    JE USE_EASY

    CMP difficulty,2
    JE USE_MEDIUM

    JMP USE_HARD


USE_EASY:

    LEA SI,easy_words
    LEA DI,easy_lengths

    JMP GENERATE_INDEX


USE_MEDIUM:

    LEA SI,medium_words
    LEA DI,medium_lengths

    JMP GENERATE_INDEX


USE_HARD:

    LEA SI,hard_words
    LEA DI,hard_lengths


GENERATE_INDEX:

    ; Get system clock

    MOV AH,2CH
    INT 21H

    ; Use seconds + hundredths

    MOV AL,DL
    ADD AL,DH

    MOV AH,0

    MOV BL,3

    DIV BL

    ; AH contains remainder: 0, 1 or 2

    MOV BL,AH
    MOV BH,0

    ; Get selected word length

    MOV AL,[DI+BX]
    MOV word_len,AL

    ; Calculate word offset according to difficulty

    MOV AX,BX

    CMP difficulty,1
    JE EASY_OFFSET

    CMP difficulty,2
    JE MEDIUM_OFFSET

    JMP HARD_OFFSET


; Easy word slot = 5 bytes

EASY_OFFSET:

    MOV DX,AX

    SHL AX,1
    SHL AX,1

    ADD AX,DX

    JMP OFFSET_READY


; Medium word slot = 6 bytes

MEDIUM_OFFSET:

    MOV DX,AX

    SHL AX,1

    ADD AX,DX

    SHL AX,1

    JMP OFFSET_READY


; Hard word slot = 8 bytes

HARD_OFFSET:

    SHL AX,1
    SHL AX,1
    SHL AX,1


OFFSET_READY:

    ADD SI,AX

    ; Copy selected word into secret_word

    LEA DI,secret_word

    MOV CL,word_len
    MOV CH,0

    REP MOVSB

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX

    RET

select_random_word ENDP


; =====================================================
; FEATURE 3: DISPLAY HIDDEN WORD
; =====================================================

display_word PROC

    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    LEA DX,msg_hidden
    MOV AH,9
    INT 21H

    XOR SI,SI

    MOV CL,word_len
    MOV CH,0

DISPLAY_LOOP:


    MOV AL,secret_word[SI]

    SUB AL,'A'

    XOR BH,BH
    MOV BL,AL

    CMP guessed[BX],1
    JE SHOW_LETTER

    MOV DL,'_'

    JMP PRINT_CHARACTER


SHOW_LETTER:

    MOV DL,secret_word[SI]


PRINT_CHARACTER:
    

    MOV AH,2
    INT 21H

    MOV DL,' '
    MOV AH,2
    INT 21H

    INC SI

    LOOP DISPLAY_LOOP

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX

    RET

display_word ENDP


; =====================================================
; FEATURE 3: READ AND VALIDATE LETTER
; =====================================================

read_guess PROC

READ_AGAIN:

    LEA DX,msg_guess
    MOV AH,9
    INT 21H

    CALL read_line

    ; Exactly one character is required

    CMP input_buf+1,1
    JNE INVALID_GUESS

    MOV AL,input_buf+2

    ; Convert lowercase to uppercase

    CMP AL,'a'
    JB CHECK_UPPERCASE

    CMP AL,'z'
    JA INVALID_GUESS

    SUB AL,20H


CHECK_UPPERCASE:

    CMP AL,'A'
    JB INVALID_GUESS

    CMP AL,'Z'
    JA INVALID_GUESS

    MOV current_guess,AL

    RET


INVALID_GUESS:

    LEA DX,msg_invalid_letter
    MOV AH,9
    INT 21H

    JMP READ_AGAIN

read_guess ENDP


; =====================================================
; FEATURE 4: CHECK DUPLICATE GUESS
; =====================================================

check_duplicate PROC

    PUSH BX

    MOV AL,current_guess

    SUB AL,'A'

    XOR BH,BH
    MOV BL,AL

    CMP guessed[BX],1
    JE ALREADY_GUESSED

    ; Mark new letter as guessed

    MOV guessed[BX],1

    MOV AL,0

    JMP DUPLICATE_FINISHED


ALREADY_GUESSED:

    MOV AL,1


DUPLICATE_FINISHED:

    POP BX

    RET

check_duplicate ENDP


; =====================================================
; FEATURE 3: CHECK LETTER IN SECRET WORD
; =====================================================

check_guess PROC
    
    CALL put_current_guess_into_guesses

    PUSH BX
    PUSH CX
    PUSH SI

    XOR SI,SI

    MOV CL,word_len
    MOV CH,0

    MOV BL,0

    MOV AL,current_guess


CHECK_LETTER:

    CMP AL,secret_word[SI]
    JNE NEXT_POSITION

    MOV BL,1


NEXT_POSITION:

    INC SI

    LOOP CHECK_LETTER

    MOV AL,BL

    POP SI
    POP CX
    POP BX

    RET

check_guess ENDP


; =====================================================
; FEATURE 5: CHECK WIN CONDITION
; =====================================================

check_win PROC

    PUSH BX
    PUSH CX
    PUSH SI

    XOR SI,SI

    MOV CL,word_len
    MOV CH,0


CHECK_ALL_LETTERS:

    MOV AL,secret_word[SI]

    SUB AL,'A'

    XOR BH,BH
    MOV BL,AL

    CMP guessed[BX],1

    JNE NOT_WON

    INC SI

    LOOP CHECK_ALL_LETTERS

    MOV AL,1

    JMP FINISH_WIN


NOT_WON:

    MOV AL,0


FINISH_WIN:

    POP SI
    POP CX
    POP BX

    RET

check_win ENDP


; =====================================================
; FEATURE 5: DRAW HANGMAN
; =====================================================

draw_hangman PROC

    PUSH DX

    CMP wrong_count,0
    JE DRAW0

    CMP wrong_count,1
    JE DRAW1

    CMP wrong_count,2
    JE DRAW2

    CMP wrong_count,3
    JE DRAW3

    CMP wrong_count,4
    JE DRAW4

    CMP wrong_count,5
    JE DRAW5

    JMP DRAW6


DRAW0:

    LEA DX,stage0
    JMP PRINT_DRAWING

DRAW1:

    LEA DX,stage1
    JMP PRINT_DRAWING

DRAW2:

    LEA DX,stage2
    JMP PRINT_DRAWING

DRAW3:

    LEA DX,stage3
    JMP PRINT_DRAWING

DRAW4:

    LEA DX,stage4
    JMP PRINT_DRAWING

DRAW5:

    LEA DX,stage5
    JMP PRINT_DRAWING

DRAW6:

    LEA DX,stage6


PRINT_DRAWING:

    MOV AH,9
    INT 21H

    POP DX

    RET

draw_hangman ENDP


; =====================================================
; FEATURE 5: DISPLAY ATTEMPTS
; =====================================================

display_attempts PROC

    PUSH AX
    PUSH DX

    LEA DX,msg_attempts
    MOV AH,9
    INT 21H

    MOV DL,wrong_count
    ADD DL,30H

    MOV AH,2
    INT 21H

    MOV DL,'/'
    MOV AH,2
    INT 21H

    MOV DL,'6'
    MOV AH,2
    INT 21H

    POP DX
    POP AX

    RET

display_attempts ENDP


; =====================================================
; FEATURE 5: DISPLAY CORRECT ANSWER
; =====================================================

display_answer PROC

    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR SI,SI

    MOV CL,word_len
    MOV CH,0


ANSWER_LOOP:

    MOV DL,secret_word[SI]

    MOV AH,2
    INT 21H

    INC SI

    LOOP ANSWER_LOOP

    POP SI
    POP DX
    POP CX
    POP AX

    RET

display_answer ENDP


; =====================================================
; FEATURE 6: DISPLAY SCORE AND REPLAY
; =====================================================

display_score PROC

    PUSH AX
    PUSH DX

    LEA DX,msg_score
    MOV AH,9
    INT 21H

    MOV DL,correct_count
    ADD DL,30H

    MOV AH,2
    INT 21H

    LEA DX,msg_wrong_score
    MOV AH,9
    INT 21H

    MOV DL,wrong_count
    ADD DL,30H

    MOV AH,2
    INT 21H

    POP DX
    POP AX

    RET

display_score ENDP

record_word_state PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    XOR SI, SI
    MOV CL, word_len
    MOV CH, 0

RECORD_LOOP:
    MOV AL, secret_word[SI]
    SUB AL, 'A'
    XOR BH, BH
    MOV BL, AL

    CMP guessed[BX], 1
    JE RECORD_LETTER

    MOV DL, '_'
    JMP SAVE_CHAR

RECORD_LETTER:
    MOV DL, secret_word[SI]

SAVE_CHAR:
    CALL put_char_into_word_states
    INC SI
    LOOP RECORD_LOOP

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
record_word_state ENDP


put_char_into_word_states PROC
    ;input = DL
    push SI
    MOV SI, word_states_idx
    MOV word_states[SI], DL
    INC word_states_idx
    POP SI
    
    ret
ENDP  

put_current_guess_into_guesses PROC
    PUSH SI
    PUSH AX
    MOV SI, total_moves
    MOV AL, current_guess
    MOV guesses[SI], AL
    POP AX
    POP SI
    
    ret
ENDP

put_correct_guess_into_guess_results PROC
    PUSH SI
    
    MOV SI, total_moves
    MOV guess_results[SI], 1
    
    POP SI
    ret
ENDP

put_wrong_guess_into_guess_results PROC
    PUSH SI
    
    MOV SI, total_moves
    MOV guess_results[SI], 0
    
    POP SI
    ret
ENDP

increase_total_moves PROC
    INC total_moves
    ret
ENDP

show_replay PROC
    PUSH SI
    PUSH DI
    PUSH CX
    PUSH DX
    PUSH BX
    
    MOV SI, 0
    MOV DI, 0
    MOV CX, 0
    MOV BL, 0           ; Local wrong-guess counter
    
    MOV AH, 2
    MOV DL, 10
    INT 21h
    
    MOV AH, 2
    MOV DL, 13
    INT 21h
    
    main_loop:
    
    CMP CX, total_moves
    JGE main_loop_end  
    
    CALL clear_screen
    
    LEA DX, msg_current_move_showing
    MOV AH, 9
    INT 21h
    
    MOV DL, CL
    ADD DL, 48
    MOV AH, 2
    INT 21h
    
    MOV AH, 2
    MOV DL, 10
    INT 21h
    
    MOV AH, 2
    MOV DL, 13
    INT 21h

    ; --- Show guessed letter ---
    LEA DX, msg_your_guess_was
    MOV AH, 9
    INT 21h

    MOV DL, guesses[SI]
    MOV AH, 2
    INT 21h

    MOV AH, 2
    MOV DL, 10
    INT 21h

    MOV AH, 2
    MOV DL, 13
    INT 21h

    ; --- Show if guess was correct or wrong ---
    CMP guess_results[SI], 1
    JE replay_guess_correct

    INC BL              ; Track local wrong guess

    LEA DX, msg_the_guess_was_wrong
    MOV AH, 9
    INT 21h
    JMP replay_result_done

    replay_guess_correct:
    LEA DX, msg_the_guess_was_correct
    MOV AH, 9
    INT 21h

    replay_result_done:
    MOV AH, 2
    MOV DL, 10
    INT 21h

    MOV AH, 2
    MOV DL, 13
    INT 21h
    ; ------------------------------------------
    
    LEA DX, msg_wordd
    MOV AH, 9
    INT 21h
    
    
    word_display_loop_setup:
    PUSH CX
    MOV CX, 0
    
    word_display_loop:
    CMP CL, word_len
    JGE word_display_loop_end
    
    MOV DL, word_states[DI]
    MOV AH, 2
    INT 21h
    INC CX
    INC DI
    JMP word_display_loop
    
    word_display_loop_end:
    POP CX

    ; --- Draw hangman for current replay state ---
    CALL show_hangman_replay
    
    MOV AH, 2
    MOV DL, 10
    INT 21h
    
    MOV AH, 2
    MOV DL, 13
    INT 21h
    
    CALL delay_1_5s
    
    INC SI
    INC CX
    JMP main_loop
    
    main_loop_end:
    
    POP BX
    POP DX
    POP CX
    POP DI
    POP SI
    
    ret

ENDP

show_hangman_replay PROC
    ; Input: BL = wrong guesses count so far
    PUSH AX
    PUSH DX

    CMP BL, 0
    JE REPLAY_DRAW0

    CMP BL, 1
    JE REPLAY_DRAW1

    CMP BL, 2
    JE REPLAY_DRAW2

    CMP BL, 3
    JE REPLAY_DRAW3

    CMP BL, 4
    JE REPLAY_DRAW4

    CMP BL, 5
    JE REPLAY_DRAW5

    JMP REPLAY_DRAW6


REPLAY_DRAW0:
    LEA DX, stage0
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW1:
    LEA DX, stage1
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW2:
    LEA DX, stage2
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW3:
    LEA DX, stage3
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW4:
    LEA DX, stage4
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW5:
    LEA DX, stage5
    JMP REPLAY_PRINT_DRAWING

REPLAY_DRAW6:
    LEA DX, stage6


REPLAY_PRINT_DRAWING:
    MOV AH, 9
    INT 21H

    POP DX
    POP AX

    RET

ENDP 

delay_1_5s PROC
    PUSH AX
    PUSH CX
    PUSH DX

    MOV AH, 86H      ; BIOS Wait function
    MOV CX, 0016H    ; High word of 1,500,000 (0016E360h)
    MOV DX, 0E360H   ; Low word of 1,500,000 (leading 0 required for hex)
    INT 15H

    POP DX
    POP CX
    POP AX
    RET
delay_1_5s ENDP




END MAIN



