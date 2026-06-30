; //-----------------------------------------------------------------
; // Zona 1: Constantes 
; //-----------------------------------------------------------------

WRITE       EQU FFFEh
READ        EQU FFFFh
INITIAL_SP        EQU FDFFh
CURSOR        EQU FFFCh
CURSOR_INIT     EQU FFFFh

TIMER_UNITS     EQU FFF6h
TIMER_ACTIVATOR   EQU FFF7h

FIM_TEXTO       EQU '@'
FIM_INIMS           EQU 255
ESPACO        EQU ' '
TIRO_GRAPH      EQU '*'
COMPRIMENTO_NAVE  EQU 3
INIM_PADDING    EQU 4
TIROS_QUANT     EQU 1

ON          EQU 1
OFF         EQU 0

LINHA_NAVE          EQU 23

;//-----------------------------------------------------------------
;// Zona 2: Variáveis
;//-----------------------------------------------------------------

          orig 8000h
colunaEsquerdaNave  WORD 40d
colunaDireitaNave WORD 42d
velocidade_nave   WORD 1

NAVE_GRAPH        STR '*^*', FIM_TEXTO
INIM_GRAPH        STR '#%#', FIM_TEXTO
UI                  STR ' SCORE: 00000                      SPACE INVADERS                     LIVES: 3', FIM_TEXTO
mensagemBoa         STR 'YOU WIN!', FIM_TEXTO
mensagemRuim        STR 'YOU LOST!', FIM_TEXTO

vidas       WORD 3
debugValue          WORD '0'
perdeu              WORD OFF
ganhou              WORD OFF

tirosAtivos     WORD OFF ;//binario
tirosCoordsX    WORD 0d
tirosCoordsY    WORD LINHA_NAVE;// se move com update

inimigosAtivos      STR ON, ON, ON, ON, ON, ON, ON, ON, ON, ON, ON, FIM_INIMS
inimigosCoordsX     STR  8, 19, 30, 41, 53, 69, 16, 27, 38, 49, 60, FIM_INIMS
inimigosCoordsY     STR  3,  3,  3,  3,  3,  3,  5,  5,  5,  5,  5, FIM_INIMS
inimigosOriginX     STR  8, 19, 30, 41, 53, 69, 16, 27, 38, 49, 60, FIM_INIMS
inimigosOriginY     STR  3,  3,  3,  3,  3,  3,  5,  5,  5,  5,  5, FIM_INIMS
indoParaDireita     WORD ON
inimBackoff         WORD 0
inimMaxBackoff      WORD 3

;//-----------------------------------------------------------------
;// Zona 3: Interrupções
;//-----------------------------------------------------------------
    ORIG  FE00h
INT0  WORD  MoveSpaceshipLeft
INT1  WORD  MoveSpaceshipRight
INT2  WORD  atirar

    ORIG  FE0Fh
INT15   WORD  Timer

;//-----------------------------------------------------------------
;// redirecionar
;//-----------------------------------------------------------------

    ORIG  0000h
    JMP   Main

;//----------------------------------------------------------------
;// Zona 4: Funções
;//----------------------------------------------------------------

;//-----------------------------------------------------------------
;// funcao para desenhar a interface
;//-----------------------------------------------------------------

desenharUI:     PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                MOV R1, UI
                MOV R3, 0
                MOV R2, FIM_TEXTO
desenharUIle:   MOV M[CURSOR], R3
                MOV R4, M[R1]
                MOV M[WRITE], R4
                INC R3
                INC R1
                CMP M[R1], R2
                JMP.NZ desenharUIle
                POP R4
                POP R3
                POP R2
                POP R1
                RET

desenharDebugTimer:PUSH R1
                   MOV R1, 0000h
                   MOV M[CURSOR], R1
                   MOV R1, M[debugValue]
                   MOV M[WRITE], R1
                   INC M[debugValue]
                   POP R1
                   RET

;//-----------------------------------------------------------------
;// funcoes para fazer a tela de Game Over e de Vencimento
;// 
;//-----------------------------------------------------------------

checkLose: PUSH R1
           PUSH R2
           MOV R1, M[vidas]
           CMP R1, -1
           JMP.NZ notLost
           MOV R2, ON
           MOV M[perdeu], R2
notLost:   POP R2
           POP R1
           RET
           
checkWon:       PUSH R1
                PUSH R2
                PUSH R3
                MOV R1, inimigosAtivos
                MOV R3, OFF
checkWonWhile:  MOV R2, ON
                CMP M[R1], R2
                JMP.Z notWon
                INC R1
                MOV R2, FIM_INIMS
                CMP M[R1], R2
                JMP.NZ checkWonWhile
winnerTime:     MOV R2, ON
                MOV M[ganhou], R2
notWon:         POP R3
                POP R2
                POP R1
                RET

clearLine:  PUSH R1
      PUSH R2
      MOV R1, 0
      clearLineWhile: INC R1
              MOV R2, R3
              SHL R2, 8
              OR R2, R1
              MOV M[CURSOR], R2
              MOV R2, ESPACO
              MOV M[WRITE], R2                    
              CMP R1, 79
              JMP.NZ clearLineWhile
      POP R2
            POP R1
      RET
            
clearScreen:PUSH R1
            PUSH R2
            PUSH R3
            MOV R3, 0
            MOV R2, 23
clearWhile: CALL clearLine
            INC R3
            CMP R2, R3
            JMP.NZ clearWhile
            POP R3
            POP R1
            POP R2
            RET

GameOver: PUSH R1
      PUSH R2
      PUSH R3
      CALL resetInimigos
            MOV R1, mensagemRuim
            MOV R2, 12
            SHL R2, 8
            OR R2, 36
GmOverWhile:MOV M[CURSOR], R2
            MOV R3, M[R1]
      MOV M[WRITE], R3
            INC R1
            INC R2
            MOV R3, FIM_TEXTO
            CMP M[R1], R3
            JMP.NZ GmOverWhile
            POP R3
            POP R2
            POP R1
            DSI
GmOverLock: JMP GmOverLock
      RET
            
Winner:     PUSH R1
            PUSH R2
      PUSH R3
      CALL resetInimigos
            ;CALL clearScreen
            MOV R1, mensagemBoa
            MOV R2, 12
            SHL R2, 8
            OR R2, 36
WinnerWhile:MOV M[CURSOR], R2
            MOV R3, M[R1]
      MOV M[WRITE], R3
            INC R1
            INC R2
            MOV R3, FIM_TEXTO
            CMP M[R1], R3
            JMP.NZ WinnerWhile
            POP R3
            POP R2
            POP R1
            DSI
WinnerLock: BR WinnerLock
      RET

;//-----------------------------------------------------------------
;// função adicionar pontos à hud de pontuação
;//-----------------------------------------------------------------

addScore: PUSH R1
          PUSH R2
          MOV R1, UI
          ADD R1, 12
          INC M[R1]
carryScr: MOV R2, '0'
          ADD R2, 10
          CMP M[R1], R2
          JMP.NZ scoreOk
          MOV R2, '0'
          MOV M[R1], R2
          DEC R1
          INC M[R1]
          MOV R2, ESPACO
          CMP M[R1], R2
          JMP.NZ carryScr
scoreOk:  POP R2
          POP R1
          RET

takeLife: PUSH R1
          MOV R1, UI
          ADD R1, 77
          DEC M[R1]
          DEC M[vidas]
          POP R1
          RET

;//-----------------------------------------------------------------
;// Função limparNave
;//-----------------------------------------------------------------

limparNave:   PUSH R1
              PUSH R2
              PUSH R3
              PUSH R4

              MOV R1, LINHA_NAVE
              SHL R1, 8
              MOV R3, M[colunaEsquerdaNave]
              OR R1, R3
              MOV R4, ESPACO
      
limparNaveWhile:MOV M[CURSOR], R1
        MOV M[WRITE], R4
        ADD R1, 1
        INC R2   ;// r2 é o contador
        CMP R2, 3
        JMP.NZ limparNaveWhile

        POP R4
        POP R3
        POP R2
        POP R1
        RET

;//-----------------------------------------------------------------
;// Função desenhar a nave
;//-----------------------------------------------------------------

desenharNave: PUSH R1
        PUSH R2
        PUSH R3
        PUSH R4
        MOV R1, 23d
        SHL R1, 8
        MOV R3, M[colunaEsquerdaNave]
        OR R1, R3
        MOV M[CURSOR], R1
        MOV R4, NAVE_GRAPH
                
desenharNaveWhile:  MOV M[CURSOR], R1
              ADD R1, 1
          MOV R3, M[R4]
          CMP R3, FIM_TEXTO
          JMP.Z fimDesenharNave
          MOV M[WRITE], R3
          ADD R4, 1
          JMP desenharNaveWhile
                    
fimDesenharNave:  POP R4
          POP R3
          POP R2
          POP R1
        RET

;//-----------------------------------------------------------------
;// Função desenhar as balas
;//-----------------------------------------------------------------

desenharTiros:    PUSH R1
          PUSH R2
          PUSH R3
          PUSH R4

          MOV R1, M[tirosCoordsY]
          MOV R2, M[tirosAtivos]
          MOV R3, M[tirosCoordsX]

          SHL R1, 8
          OR R1, R3
          MOV M[CURSOR], R1
          MOV R1, TIRO_GRAPH
          MOV M[WRITE], R1
            
          POP R4
          POP R3
          POP R2
          POP R1
          RET

;//-----------------------------------------------------------------
;// Função limpar o tiros
;//-----------------------------------------------------------------

limparTiros:  PUSH R1
        PUSH R2
        PUSH R3
        PUSH R4
        
        MOV R1, M[tirosCoordsY]
        MOV R2, M[tirosAtivos]
        MOV R3, M[tirosCoordsX]

        SHL R1, 8
        OR R1, R3
        MOV M[CURSOR], R1
        MOV R1, ESPACO
        MOV M[WRITE], R1
        
        POP R4
        POP R3
        POP R2
        POP R1
        RET
                
;//-------------------------------------------------------------------
;// Função atualizar o tiros a cada tick do timer e fazer colisoes
;//-------------------------------------------------------------------

deleteInim: PUSH R4
            PUSH R5
            MOV R4, M[R3]
            SHL R4, 8
            OR R4, M[R2]
            CALL limparInimigo
            MOV R4, OFF
            MOV M[tirosAtivos], R4
            MOV M[R1], R4
            MOV R4, 20
            MOV M[R2], R4
            MOV R4, 1
            MOV M[R3], R4
            CALL addScore
            POP R5
            POP R4
            RET



tiroColisao: PUSH R1
             PUSH R2
             PUSH R3
             PUSH R4
             PUSH R5
             MOV R1, inimigosAtivos
             MOV R2, inimigosCoordsX
             MOV R3, inimigosCoordsY
tiroColisaoWhile:MOV R4, M[tirosCoordsY]
                 SHL R4, 8
                 OR R4, M[tirosCoordsX]
                 MOV R5, M[R1]
                 CMP R5, OFF
                 JMP.Z inimigoNaoColide
                 MOV R5, M[R3]
                 SHL R5, 8
                 OR R5, M[R2]
                 CMP R5, R4
                 CALL.Z deleteInim
                 INC R5
                 CMP R5, R4
                 CALL.Z deleteInim
                 INC R5
                 CMP R5, R4
                 CALL.Z deleteInim
                 MOV R4, FIM_INIMS
inimigoNaoColide:INC R1
                 INC R2
                 INC R3
                 CMP M[R1], R4
                 JMP.NZ tiroColisaoWhile
             POP R5
             POP R4
             POP R3
             POP R2
             POP R1
             RET


tirosUpdate:  PUSH R1
              PUSH R2
              MOV R1, M[tirosAtivos]
              CMP R1, OFF
              JMP.Z tiroNaoExiste
                      CALL limparTiros
              DEC M[tirosCoordsY]
                      MOV R2, M[tirosCoordsY]
              CALL desenharTiros
              CMP R2, 0
              JMP.NZ tirosColisionar
              MOV R2, OFF
              MOV M[tirosAtivos], R2
                
tirosColisionar:MOV R1, M[tirosAtivos]
                CMP R1, ON
                CALL.Z tiroColisao
tiroNaoExiste:  POP R2
                POP R1
            RET

;//-----------------------------------------------------------------
;// Função de desenhar os inimigos
;//-----------------------------------------------------------------

desenharInimigo: PUSH R1
                 PUSH R2
                 PUSH R3
                 MOV R2, INIM_GRAPH
                 MOV R1, FIM_TEXTO
                 SUB R4, 1
                 MOV M[CURSOR], R4
                 MOV R3, ESPACO
                 MOV M[WRITE], R3
                 INC R4
                 MOV M[CURSOR], R4
desenharInimigoWhile:   MOV R3, M[R2]
                        MOV M[WRITE], R3
                        INC R4
                        MOV M[CURSOR], R4
                        INC R2
                        CMP M[R2], R1
                        JMP.NZ desenharInimigoWhile
                 MOV M[CURSOR], R4
                 MOV R3, ESPACO
                 MOV M[WRITE], R3
                 POP R3
                 POP R2
                 POP R1
                 RET

desenharInimigos: PUSH R1
                  PUSH R2
                  PUSH R3
                  PUSH R4
                  PUSH R5
                  
                  MOV R1, inimigosAtivos
                  MOV R2, inimigosCoordsX
                  MOV R3, inimigosCoordsY
                  MOV R5, ON
                  
desenharInimigosWhile:  MOV R4, M[R3]
                        SHL R4, 8
                        OR R4, M[R2]
                        CMP M[R1], R5
                        CALL.Z desenharInimigo
                        INC R1
                        INC R2
                        INC R3
                        MOV R4, FIM_INIMS
                        
                        CMP M[R1], R4
                        JMP.NZ desenharInimigosWhile
                  POP R5
                  POP R4
                  POP R3
                  POP R2
                  POP R1
                  RET

;//----------------------------------------------------------------------
;// funcoes para limpar inimigos
;//----------------------------------------------------------------------

limparInimigo:   PUSH R1
                 PUSH R2
                 PUSH R3
                 MOV R2, 0
                 MOV R1, 3
                 MOV M[CURSOR], R4
limparInimigoWhile:   MOV R3, ESPACO
                      MOV M[WRITE], R3
                      INC R4
                      INC R2
                      MOV M[CURSOR], R4
                      CMP R2, R1
                      JMP.NZ limparInimigoWhile
                 POP R3
                 POP R2
                 POP R1
                 RET

limparInimigos: PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                  
                MOV R1, inimigosAtivos
                MOV R2, inimigosCoordsX
                MOV R3, inimigosCoordsY
                  
limparInimigosWhile:  MOV R4, M[R3]
                      SHL R4, 8
                      OR R4, M[R2]
                      CALL limparInimigo
                      INC R1
                      INC R2
                      INC R3
                      MOV R4, FIM_INIMS
                      CMP M[R2], R4
                      JMP.NZ limparInimigosWhile
                        
                POP R4
                POP R3
                POP R2
                POP R1
                RET
                  
;//----------------------------------------------------------------------
;// Função de atualizar os inimigos
;//----------------------------------------------------------------------

moverInimigosY: PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                PUSH R5
                MOV R1, OFF
                CMP M[indoParaDireita], R1
                JMP.NZ flipparInimigo
                MOV R1, ON
                MOV M[indoParaDireita], R1
                JMP fimFlip

flipparInimigo: MOV M[indoParaDireita], R1
fimFlip:        MOV R1, inimigosCoordsY
                MOV R3, inimigosCoordsX
                MOV R5, inimigosAtivos
                
moverInimigosYWhile:MOV R4, M[R1]
                    SHL R4, 8
                    OR R4, M[R3]
                    CALL limparInimigo
                    
                    INC M[R1]
                    
                    MOV R4, M[R1]
                    SHL R4, 8
                    OR R4, M[R3]
                    MOV R2, OFF
                    CMP M[R5], R2
                    CALL.NZ desenharInimigo
                    INC R3
                    INC R5
                    INC R1
                    MOV R2, FIM_INIMS
                    CMP M[R1], R2
                    JMP.NZ moverInimigosYWhile
                    POP R5
                    POP R4
                    POP R3
                    POP R2
                    POP R1
                    RET
                
;//----------------------------------------------------------------------
;// funcao para mover os inimigos em X
;//----------------------------------------------------------------------

moverDireita:   INC M[R1]
                RET
                
moverEsquerda:  DEC M[R1]
                RET
                
moverInimigosX: PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                PUSH R5
                
                MOV R1, inimigosCoordsX
                MOV R3, inimigosAtivos
                MOV R5, inimigosCoordsY
moverInimXWhile:CMP M[indoParaDireita], R2
                CALL.Z moverEsquerda
                CMP M[indoParaDireita], R2
                CALL.NZ moverDireita
                
                MOV R4, M[R5]
                SHL R4, 8
                OR R4, M[R1]
                CMP M[R3], R2
                CALL.NZ desenharInimigo
                
                INC R1
                INC R5
                INC R3
                MOV R4, FIM_INIMS
                CMP M[R1], R4
                JMP.NZ moverInimXWhile
                POP R5
                POP R4
                POP R3
                POP R2
                POP R1
                RET
                
;//-------------------------------------------------------------------
;// mover os inimigos nas duas posições
;//-------------------------------------------------------------------

moverInimigos:  PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                CALL moverInimigosX
                MOV R1, inimigosCoordsX
                MOV R2, inimigosAtivos
                
moverInimsWhile:MOV R3, M[R1]
                ADD R3, 2
                INC R1
                MOV R4, M[R2]
                INC R2
                CMP R4, OFF
                JMP.Z moverInimsWhile
                CMP R3, 79
                CALL.Z moverInimigosY
                CMP R3, 79
                JMP.Z fimMoverInims
                SUB R3, 2
                CMP R3, 0
                CALL.Z moverInimigosY
                CMP R3, 0
                JMP.Z fimMoverInims
                MOV R3, FIM_INIMS
                CMP M[R1], R3
                JMP.NZ moverInimsWhile
                
fimMoverInims:  POP R4
                POP R3
                POP R2
                POP R1
                RET


;//-------------------------------------------------------------------
;// reiniciar os inimigos na sua origem
;//-------------------------------------------------------------------

resetInimigos:  PUSH R1
                PUSH R2
                PUSH R3
                PUSH R4
                PUSH R5
                PUSH R6
                CALL limparInimigos
                MOV R1, inimigosAtivos
                MOV R2, inimigosCoordsX
                MOV R3, inimigosCoordsY
                MOV R4, inimigosOriginX
                MOV R5, inimigosOriginY
resetInimsWhile:MOV R6, M[R4]
                MOV M[R2], R6
                MOV R6, M[R5]
                MOV M[R3], R6
                MOV R6, ON
                MOV M[R1], R6
                INC R1
                INC R2
                INC R3
                INC R4
                INC R5
                MOV R6, FIM_INIMS
                CMP M[R1], R6
                JMP.NZ resetInimsWhile
                
                CALL takeLife
                POP R6
                POP R5
                POP R4
                POP R3
                POP R2
                POP R1
                RET


;//-------------------------------------------------------------------
;// checar se a nave colidiu com o player
;//-------------------------------------------------------------------

inimCol:        PUSH R1
                PUSH R2
                PUSH R3
                
                MOV R1, inimigosCoordsY
inimColWhile:   MOV R2, 23
                CMP M[R1], R2
                CALL.Z resetInimigos
                INC R1
                MOV R2, FIM_INIMS
                CMP M[R1], R2
                JMP.NZ inimColWhile
                POP R3
                POP R2
                POP R1
                RET

;//----------------------------------------------------------------------
;// atualizar inimigos no loop do jogo
;//----------------------------------------------------------------------

inimigosUpdate: CALL moverInimigos
                CALL inimCol
                RET


;//---------------------------------------------------------------------
;// rotinas de interrupcao
;//---------------------------------------------------------------------

;//----------------------------------------------------------------------
;// Função controle, nave para esquerda
;//----------------------------------------------------------------------

MoveSpaceshipLeft:  PUSH R1
          PUSH R2

          CALL limparNave

          MOV R1, M[ colunaEsquerdaNave ]
          MOV R2, M[ colunaDireitaNave ]
          
          CMP R1, 0
          JMP.Z colisaoTelaLeft

          DEC M[ colunaEsquerdaNave ]
          DEC M[ colunaDireitaNave ]

          colisaoTelaLeft: CALL desenharNave

          POP R2
          POP R1

          RTI

;//----------------------------------------------------------------------
;// funcao controle mover nave para direita
;//----------------------------------------------------------------------

MoveSpaceshipRight: PUSH R1
          PUSH R2
          CALL limparNave

          MOV R1, M[ colunaEsquerdaNave ]
          MOV R2, M[ colunaDireitaNave ]

          CMP R2, 79
          JMP.Z colisaoTelaRight

          INC M[ colunaEsquerdaNave ]
          INC M[ colunaDireitaNave ]

          colisaoTelaRight: CALL desenharNave

          POP R2
          POP R1

          RTI

;//----------------------------------------------------------------------
;// funcao controle atirar projétil
;//----------------------------------------------------------------------

atirar:   PUSH R1
      PUSH R2
      PUSH R3
      MOV R1, M[tirosAtivos]
      CMP R1, OFF
      JMP.Z declararTiro
      JMP tiroExiste
      
declararTiro: MOV R1, LINHA_NAVE
        DEC R1
                MOV M[tirosCoordsY], R1
        MOV R1, ON
        MOV M[tirosAtivos], R1
        MOV R1, M[colunaEsquerdaNave]
                INC R1
        MOV M[tirosCoordsX], R1
                CALL desenharTiros

tiroExiste: CALL tirosUpdate
      POP R3
      POP R2
      POP R1
      RTI

;//---------------------------------------------------------------------
;// Função configurar timer
;//---------------------------------------------------------------------

configurarTimer:PUSH R1
          MOV R1, 2
          MOV M[ TIMER_UNITS ], R1
          MOV R1, ON
          MOV M[ TIMER_ACTIVATOR ], R1
          POP R1
          RET

;//---------------------------------------------------------------------
;// contador para os inimigos se movimentarem
;// mais devagar
;//---------------------------------------------------------------------

incBackoff:     PUSH R1
                PUSH R2
                MOV R2, M[inimMaxBackoff]
                INC M[inimBackoff]
                INC R2
                CMP M[inimBackoff], R2
                JMP.NZ incBackoffCont
                MOV R2, 0
                MOV M[inimBackoff], R2
incBackoffCont: POP R2
                POP R1
                RET

;//---------------------------------------------------------------------
;// iniciar o timer
;//---------------------------------------------------------------------

Timer:  PUSH R1
        CALL checkWon
        CALL checkLose
        MOV R1, ON
        CMP M[perdeu], R1
        CALL.Z GameOver
        CMP M[ganhou], R1
        CALL.Z Winner
        
        CALL desenharUI
        CALL tirosUpdate
        CALL incBackoff
        MOV R1, M[inimBackoff]
        CMP M[inimMaxBackoff], R1
        CALL.Z inimigosUpdate
        CALL configurarTimer
    POP R1
    RTI

;//----------------------------------------------------------------------
;// função principal
;//----------------------------------------------------------------------

Main: ENI
        MOV R1, INITIAL_SP
    MOV SP, R1
    MOV R1, CURSOR_INIT
    MOV M[CURSOR], R1
        CALL configurarTimer
    CALL desenharNave
        CALL desenharUI
        CALL desenharInimigos

Cycle: BR Cycle
Halt:   BR Halt