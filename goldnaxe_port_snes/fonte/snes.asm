; ---------------------------------------------------------------------------
; Golden Axe / SNES - lado da CPU do SNES: video, controles e som
; O codigo e' copiado para $7F:8000 e roda da WRAM (deixa a ROM livre para o SA-1).
; Convencao: M=16, X=16, D=$0000, DBR=$7E
; ---------------------------------------------------------------------------
; comunicacao pela I-RAM ($3200 no SNES = $0200 no SA-1)
.DEFINE C_TIQUE  $3200          ; SNES -> SA-1: contador de VBlank
.DEFINE C_PRONTO $3202          ; SA-1 -> SNES: contador de quadros montados
.DEFINE C_MONTA  $3242          ; SA-1 -> SNES: refazendo o estado, nao ler
.DEFINE C_DES    $3244          ; SNES -> SA-1: desenhando, o estado ja foi lido
.DEFINE C_LIDO   $3204          ; SNES -> SA-1: ultimo quadro lido
.DEFINE C_P1P2   $3206
.DEFINE C_SVC    $3208
.DEFINE C_EST    $3210          ; estado do video: ver est_* em sa1.asm

; memoria baixa (visivel com DBR 0 e $7E)
.DEFINE W      $10
.DEFINE CAM    $12              ; 0 = frente (BG1), 2 = fundo (BG2)
.DEFINE CAML   $14              ; deslocamento na LUT: 0 / $4000
.DEFINE CAMD   $16              ; deslocamento no mapa: 0 / $1000
.DEFINE CHV    $18
.DEFINE COD    $1A
.DEFINE PP     $1C
.DEFINE MEIA   $1E
.DEFINE SL     $20
.DEFINE SRC    $22
.DEFINE DST    $24
.DEFINE TX     $26
.DEFINE TY     $28
.DEFINE CNT    $2A
.DEFINE R1     $2C
.DEFINE R2     $2E
.DEFINE R3     $30
.DEFINE R4     $32
.DEFINE TQ     $34              ; quadros exibidos (carimbo)
.DEFINE BANCO  $36              ; banco de tiles << 12
.DEFINE QN     $38              ; fim da fila de DMA
.DEFINE QI     $3A              ; proximo da fila
.DEFINE PRONTO $3C
.DEFINE BRANCO $3E              ; tela apagada
.DEFINE TUDO   $40              ; redesenhar tudo
.DEFINE CBUF   $42              ; proximo byte livre no buffer de tiles
.DEFINE SLN    $44              ; slots de tile ja usados
.DEFINE PONT   $46              ; ponteiro do relogio
.DEFINE VCOL   $48              ; coluna da varredura
.DEFINE NOAM   $4A
.DEFINE SPX    $4C
.DEFINE SPY    $4E
.DEFINE SPA    $50
.DEFINE SPE    $52
.DEFINE SPR0   $54
.DEFINE REGP   $56
.DEFINE NLIV   $58              ; unidades livres de VRAM de sprite
.DEFINE CGSUJO $5A
.DEFINE VISTO  $5C
.DEFINE TQSOLT $5E
.DEFINE VLIN   $60
.DEFINE R5     $62
.DEFINE R6     $64
.DEFINE R7     $66
.DEFINE R8     $68
.DEFINE PGB    $6A              ; 4 palavras: paginas da camada atual (<<12)
.DEFINE TIQUE  $72
.DEFINE N1     $74              ; rascunho da NMI
.DEFINE N2     $76
.DEFINE N3     $C8
.DEFINE N4     $CA
.DEFINE BRILHO $78
.DEFINE REDTXT $7A
.DEFINE BGVT   $7C

.DEFINE POSX   $80              ; por camada (+CAM): scroll x, y, coluna e linha iniciais desenhadas
.DEFINE POSY   $84
.DEFINE COL0   $88
.DEFINE LIN0   $8C
.DEFINE PGS    $90              ; registro de paginas
.DEFINE EXX    $94
.DEFINE EYY    $98
.DEFINE VX     $9C
.DEFINE ULTT   $9E

.DEFINE PTR    $B0              ; 24 bits
.DEFINE CNF    $B4
.DEFINE CNFD   $B6
.DEFINE LBM    $B8
.DEFINE CNP    $BA
.DEFINE PGANT  $BC
.DEFINE CBS    $C0              ; coluna atual: origem e base no mapa
.DEFINE CBD    $C2
.DEFINE PTR2   $C4
.DEFINE SUJN   $CC              ; tamanho da lista SUJL
.DEFINE PLI    $CE              ; rodizio das metades de paleta
.DEFINE TCI    $EC              ; rodizio das cores do texto
.DEFINE CARC   $EE              ; coluna a carimbar
.DEFINE CNB    $F0
.DEFINE BASE   $F2
.DEFINE CLS    $E8              ; uso do pen 0 no tile: 0, 2 (pouco), 4 (muito)
.DEFINE MELH   $EA
.DEFINE NAPX   12               ; paletas aproximadas: PALH e SLOTH = $80 + indice
.DEFINE APT    $8D20            ; NAPX x 8: pen S16 -> pen do SNES
.DEFINE APS    $8D80            ; NAPX x subpaleta (0-5), $FFFF = livre
.DEFINE APRX   $8D9A            ; quantas ha
.DEFINE APTQ   $8D9C            ; quadro da ultima revisao
.DEFINE APMUD  $8D9E            ; alguma cor mudou desde entao
.DEFINE RMA    $7FB0            ; remapeamento do tile atual: mascaras dos planos 0-1
.DEFINE RMB    $7FC0            ; e 2-3
.DEFINE RMQ    $7FD0            ; planos da linha: ~p0 p0 ~p1 p1 ~p2 p2
.DEFINE RMO    $7FDC
.DEFINE RMT    $7FE0
.DEFINE PFT    $1CC0            ; 128: 1 = ha tiles desta paleta contando com pen 0 = cor de fundo
.DEFINE DVP    $1D40            ; chave PP em exame
.DEFINE DVN    $1D42            ; quadros seguidos em que ela divergiu
.DEFINE FDONO  $7FA8             ; paleta S16 que da a cor de fundo (pen 0 da cena); $FFFF = nenhuma
.DEFINE FCOR   $7FAA
.DEFINE DX     $F4
.DEFINE DY     $F6

.DEFINE FILA   $0200            ; 256 x (vram, origem, banco, tamanho|$8000 = coluna)
.DEFINE SCACHE $0A00            ; 64 x 32: quadro, carimbo, n, unidades
.DEFINE FCACHE $1200            ; quadro -> entrada+1
.DEFINE LIVRES $16A0            ; pilha de unidades livres
.DEFINE OAMB   $1700
.DEFINE CGBUF  $1920
.DEFINE SPAL   $1B20            ; 8 x paleta S16 (ou $FFFF)
.DEFINE SPALT  $1B30            ; carimbos
.DEFINE HUSO   $1B40            ; 12 x em uso
.DEFINE HDONO  $1B58            ; 12 x paleta dona (indice em PALH)
.DEFINE TPK    $1B70            ; 8 x (paleta<<8 | trio) + 1
.DEFINE SUJA   $1B80            ; 128: colunas a enviar
.DEFINE HC     $1C00            ; 12 x 16: cores S16 de cada metade
.DEFINE PALH   $8E00            ; 384: chave PP -> metade ($FF = nenhuma)
.DEFINE SLOTH  $8800            ; slot -> metade
; pilha em $1DC0-$1FFF
.DEFINE TMAPA  $2800            ; mapa do BG3
.DEFINE MB     $3000            ; mapas do BG1/BG2 por coluna
.DEFINE SH     $5000            ; palavras S16 correspondentes
.DEFINE TSH    $7000            ; texto S16: 28 x 80 bytes
.DEFINE TMIN   $7900            ; por linha
.DEFINE TMAX   $7940
.DEFINE TSUJ   $7980
.DEFINE TCRUZ  $79C0
.DEFINE BSL    $7A00            ; por faixa: deslocamentos esquerdo e direito
.DEFINE BSR    $7A08
.DEFINE TRAW   $7A10            ; cores S16 em uso no texto
.DEFINE LBUF   $7B00            ; linhas para DMA: 8 x 128
.DEFINE LBN    $7F00
.DEFINE SUJL   $7F10            ; lista das colunas a enviar
.DEFINE HPEN   $7F90            ; 12 x pen que substitui o 0 opaco (0 = nao precisa)
.DEFINE DT     $F8
.DEFINE DS     $FA
.DEFINE DM     $FC
.DEFINE DK     $FE
.DEFINE CHAVES $8000            ; slot -> deslocamento na LUT
.DEFINE UNT    $9000            ; 64 x 64: palavra de tile de cada unidade do quadro
.DEFINE CARIM  $A000            ; slot*2 -> carimbo
.DEFINE SRAW   $8C00            ; 8 x 32: cores S16 das paletas de sprite
.DEFINE USO    $8D00
.DEFINE TBUF   $A800            ; tiles convertidos
.DEFINE LSPR   $F000            ; copia da tabela de sprites (128 x 16)
.DEFINE LUT    $7F0000
.DEFINE NSLOT  960
.DEFINE ORCAM  5300             ; orcamento por VBlank, em bytes de DMA (cada pedido custa 130 a mais)

.DEFINE PERFIL $D0              ; so com -D MEDE: linhas gastas por fase
.MACRO FASE
.IFDEF MEDE
        ldx #\1*2
        jsr mede
.ENDIF
.ENDM

.BANK 0 SLOT 0
.SECTION "snes" SEMIFREE
.ACCU 16
.INDEX 16
zero:   .DW 0
nada:   rti
irq:    rti
nmi:    jml $7F0000+nmi2

.ACCU 8
.INDEX 8
reset:
        sei
        clc
        xce
        rep #$38
        ldx #$1FFF
        txs
        lda #$0000
        tcd
        sep #$20
        pha
        plb
        lda #$80
        sta $2100
        stz $4200
        stz $420B
        stz $420C
        lda #$20
        sta $2200              ; SA-1 parado
        stz $2220
        lda #1
        sta $2221
        inc a
        sta $2222
        inc a
        sta $2223
        stz $2224
        lda #$80
        sta $2226
        stz $2228
        lda #$FF
        sta $2229
        ; registradores de video
        ldx #$0001
-       stz $2100,x
        stz $2100,x
        inx
        cpx #$0034
        bne -
        lda #$80
        sta $2115
        lda #$30
        sta $2130
        lda #$E0
        sta $2132
        ; WRAM = 0
        stz $2181
        stz $2182
        stz $2183
        ldx #$8008
        stx $4300
        ldx #zero
        stx $4302
        stz $4304
        ldx #$0000
        stx $4305
        lda #1
        sta $420B
        stx $4305
        sta $420B
        ; VRAM = 0
        ldx #$0000
        stx $2116
        ldx #$1809
        stx $4300
        ldx #zero
        stx $4302
        ldx #$0000
        stx $4305
        sta $420B
        ; fonte
        ldx #$6000
        stx $2116
        ldx #$1801
        stx $4300
        ldx #FONTE&$FFFF
        stx $4302
        lda #FONTE>>16
        sta $4304
        ldx #$2000
        stx $4305
        lda #1
        sta $420B
        ; BW-RAM e I-RAM = 0
        rep #$20
        lda #$0000
        ldx #$07FE
-       sta $3000,x
        dex
        dex
        bpl -
        ldx #$0000
-       sta.l $400000,x
        sta.l $410000,x
        sta.l $420000,x
        sta.l $430000,x
        inx
        inx
        bne -
        ; codigo para a WRAM
        ldx #$0000
-       lda.l $008000,x
        sta.l $7F8000,x
        inx
        inx
        cpx #$8000
        bne -
        jml $7F0000+inicio

inicio:
        sep #$20
        lda #$62
        sta $2101
        lda #$09
        sta $2105
        lda #$71
        sta $2107
        lda #$79
        sta $2108
        lda #$3C
        sta $2109
        stz $210B
        lda #$06
        sta $210C
        lda #$17
        sta $212C
        rep #$20
        lda #sa1_inicio
        sta $2203
        lda #$FFFF
        sta C_P1P2
        lda #$FF00
        sta C_SVC
        jsr som_inicio
        sep #$20
        stz $2200              ; SA-1 roda
        lda #$81
        sta $4200
        lda #$7E
        pha
        plb
        rep #$20
        lda #1
        sta BRANCO
        sta TUDO
        jsr zera_sprites

; ================================================================ laco principal
laco:
        FASE 0
-       jsr som_ocio
        lda.l C_MONTA&$FFFF
        bne -
        lda.l C_PRONTO&$FFFF
        cmp.b VISTO
        beq -
        FASE 1
        lda.l C_PRONTO&$FFFF
        sta.b R8
        inc.b TQ
        stz.b QN
        stz.b QI
        stz.w LBN
        lda #TBUF
        sta.b CBUF
        ; estado montado pelo SA-1
        lda.l C_EST+12         ; bit 5 = tela ligada
        and #$0020
        bne ligada
        lda.b BRANCO
        bne +
        lda #1
        sta.b BRANCO
        sep #$20
        lda #$80
        sta.l $002100
        rep #$20
+       lda #1
        sta.b TUDO
        lda.b R8
        sta.b VISTO
        sta.l C_LIDO&$FFFF
        jsr som
        jmp laco
ligada:
        lda.l C_EST+14         ; banco de tiles
        and #$0003
        xba
        asl a
        asl a
        asl a
        asl a
        cmp.b BANCO
        beq +
        sta.b BANCO
        lda #1
        sta.b TUDO
+       lda.l C_EST+16
        sta.b VX
        lda.l C_EST+0
        sta.b EXX
        lda.l C_EST+2
        sta.b EYY
        lda.l C_EST+4
        sta.b PGS
        lda.l C_EST+6
        sta.b EXX+2
        lda.l C_EST+8
        sta.b EYY+2
        lda.l C_EST+10
        sta.b PGS+2
        ; copia a tabela de sprites e libera o SA-1 ja (canal 7: o VBlank usa o 0)
        lda #LSPR
        sta.l $002181
        lda #$8000
        sta.l $004370
        lda #$0000
        sta.l $004372
        lda #$0800
        sta.l $004375
        sep #$20
        lda #$00
        sta.l $002183
        lda #$40
        sta.l $004374
        lda #$80
        sta.l $00420B
        rep #$20
        lda.b R8
        sta.b VISTO
        sta.l C_LIDO&$FFFF     ; o SA-1 ja pode montar o proximo
        ldx #4                 ; em jogo: ate 4 quadros sem desenho; carregando: 1
        lda.b BRANCO
        beq +
        ldx #1
+       txa
        sta.l C_DES&$FFFF
        jsr sprites
        FASE 2
        jsr som
        lda.b TUDO
        beq +
        jsr recomeca
+       lda.b TUDO
        bne +
        jsr diverge
        bcs fx_red
        jsr revisa
        bcc +
fx_red: lda #1                 ; redesenha tudo, sem apagar a tela
        sta.b TUDO
        stz.b CAM
        jsr camada
        lda #2
        sta.b CAM
        jsr camada
        stz.b TUDO
+       stz.b CAM
        jsr camada
        lda #2
        sta.b CAM
        jsr camada
        FASE 3
        jsr paletas
        FASE 4
        lda.b BRANCO
        beq +
        jsr descarrega
+       jsr texto
        lda.b BRANCO
        beq +
        jsr descarrega
+       FASE 5
        jsr envia_colunas
        FASE 6
        lda.b BRANCO
        beq normal
        ; tela apagada: descarrega ja e acende no proximo VBlank
        jsr descarrega
        lda #0
        sta.l C_DES&$FFFF
        lda #1
        sta.b PRONTO
-       lda.b PRONTO
        bne -
        stz.b BRANCO
        stz.b TUDO
        jmp laco
normal: lda #0
        sta.l C_DES&$FFFF
        lda #1
        sta.b PRONTO
-       jsr som_ocio
        lda.l C_MONTA&$FFFF    ; o SA-1 ja comecou outro quadro: o seguinte espera a leitura
        beq +
        lda.l C_DES&$FFFF
        beq +
        lda #0
        sta.l C_DES&$FFFF
+       lda.b PRONTO
        bne -
        FASE 7
        jmp laco
.IFDEF MEDE
mede:   phx                    ; soma a PERFIL,x as linhas desde a ultima chamada
-       lda.b TIQUE
        sta.b PERFIL+18
        sep #$20
        lda.l $002137
        lda.l $00213F
        lda.l $00213D
        xba
        lda.l $00213D
        and #$01
        xba
        rep #$20
        ldx.b TIQUE
        cpx.b PERFIL+18
        bne -
        clc
        adc #37                ; linhas desde o inicio do VBlank (225)
        cmp #262
        bcc +
        sbc #262
+       sta.b PERFIL+20
        txa                    ; TIQUE * 262
        asl a
        sta.b PERFIL+22
        asl a
        clc
        adc.b PERFIL+22
        sta.b PERFIL+22
        txa
        xba
        and #$FF00
        clc
        adc.b PERFIL+22
        adc.b PERFIL+20
        plx
        pha
        sec
        sbc.b PERFIL+16
        clc
        adc.b PERFIL,x
        sta.b PERFIL,x
        pla
        sta.b PERFIL+16
        rts
.ENDIF

; ---------------------------------------------------------------- recomeca caches de tiles e paletas (tela apagada)
recomeca:
        lda.b BRANCO
        bne +
        lda #1
        sta.b BRANCO
        sep #$20
        lda #$80
        sta.l $002100
        rep #$20
+       phb
        pea $0000
        plb
        plb
        stz $2181
        ldx #$8008
        stx $4300
        ldx #zero
        stx $4302
        sep #$20
        lda #$01
        sta $2183
        stz $4304
        ldx #$8000
        stx $4305
        lda #1
        sta $420B
        rep #$20
        plb
        lda #1
        sta.b SLN
        sta.b PONT
        ldx #$0016
-       stz.w HUSO,x
        dex
        dex
        bpl -
        lda #$FFFF
        ldx #$017E
-       sta.w PALH,x
        dex
        dex
        bpl -
        ldx #$007E
-       stz.w SUJA,x
        dex
        dex
        bpl -
        stz.b SUJN
        ldx #NAPX*2-2
        lda #$FFFF
-       sta.w APS,x
        dex
        dex
        bpl -
        stz.w APRX
        sta.w FDONO
        stz.w DVP
        stz.w DVN
        ldx #$007E
-       stz.w PFT,x
        dex
        dex
        bpl -
        stz.w FCOR
        stz.w CGBUF
        inc.b CGSUJO
        ldx #$000E
-       stz.w TPK,x
        dex
        dex
        bpl -
        ; texto: forca comparacao diferente
        ldx #$08BE
        lda #$FFFF
-       sta.w TSH,x
        dex
        dex
        bpl -
        rts

; ================================================================ planos de fundo
; entrada: CAM = 0 ou 2
camada:
        ldx.b CAM
        beq +
        lda #$4000
        sta.b CAML
        lda #$1000
        sta.b CAMD
        bra ++
+       stz.b CAML
        stz.b CAMD
++      ; paginas: palavra S16 com 4 nibbles
        lda.b PGS,x
        and #$000F
        xba
        asl a
        asl a
        asl a
        asl a
        sta.b PGB
        lda.b PGS,x
        and #$00F0
        xba
        sta.b PGB+2
        lda.b PGS,x
        and #$0F00
        asl a
        asl a
        asl a
        asl a
        sta.b PGB+4
        lda.b PGS,x
        and #$F000
        sta.b PGB+6
        ; posicao na camada
        lda #$00C0
        sec
        sbc.b EXX,x
        clc
        adc.b VX
        and #$03FF
        sta.b POSX,x
        lsr a
        lsr a
        lsr a
        sta.b R5               ; coluna inicial nova
        lda.b EYY,x
        and #$01FF
        sta.b POSY,x
        lsr a
        lsr a
        lsr a
        sta.b R6               ; linha inicial nova
        ; mudou de pagina?
        lda.b PGS,x
        cmp.b PGANT,x
        beq +
        sta.b PGANT,x
        lda.b TUDO
        bne cam_tudo
        ; pagina nova: a varredura completa corrige as celulas visiveis
        lda.b R5
        sta.b COL0,x
        lda.b R6
        sta.b LIN0,x
        jmp varre_tudo
+       lda.b TUDO
        beq cam_rola
cam_tudo:
        lda.b R5
        sta.b COL0,x
        sta.b TX
        lda.b R6
        sta.b LIN0,x
        lda #33
        sta.b R7
-       jsr coluna
        inc.b TX
        dec.b R7
        bne -
        rts
cam_rola:
        lda.b R5
        sec
        sbc.b COL0,x
        and #$007F
        beq rola_y
        cmp #$0021
        bcs +
        ; andou para a direita R7 colunas
        sta.b R7
        lda.b COL0,x
        clc
        adc #33
        sta.b TX
        lda.b R5
        sta.b COL0,x
-       jsr coluna
        inc.b TX
        dec.b R7
        bne -
        bra rola_y
+       cmp #$0060
        bcs +
        jmp cam_tudo_x
+
        eor #$007F
        inc a
        sta.b R7
        lda.b R5
        sta.b COL0,x
        sta.b TX
-       jsr coluna
        inc.b TX
        dec.b R7
        bne -
rola_y: ldx.b CAM
        lda.b R6
        sec
        sbc.b LIN0,x
        and #$003F
        beq varre
        cmp #$0006
        bcs +
        sta.b R7
        lda.b LIN0,x
        clc
        adc #29
        sta.b TY
        bra ++
+       cmp #$003B
        bcs +
        jmp cam_tudo_x
+
        eor #$003F
        inc a
        sta.b R7
        lda.b R6
        sta.b TY
++      lda.b R6
        sta.b LIN0,x
-       jsr linha
        inc.b TY
        dec.b R7
        bne -
        bra varre
cam_tudo_x:
        ldx.b CAM
        jmp cam_tudo

; varredura: confere 3 colunas visiveis por quadro em cada camada
varre:  lda.b CAM
        beq +
        lda.b VCOL             ; a camada de fundo avanca o contador
        clc
        adc #3
        cmp #33
        bcc ++
        lda #0
++      sta.b VCOL
+       jsr carimba
        lda.b VCOL
        ldx.b CAM
        clc
        adc.b COL0,x
        sta.b TX
        stz.b R7
        jsr confere
        inc.b TX
        jsr confere
        inc.b TX
        jsr confere
        lda.b R7
        beq fx692
        jmp varre_tudo
fx692:
        rts
; renova o carimbo dos tiles de uma coluna visivel
carimba:
        lda.b CAM
        beq +
        lda.b CARC
        inc a
        cmp #33
        bcc ++
        lda #0
++      sta.b CARC
+
carimba_col:
        ldx.b CAM
        lda.b CARC
        clc
        adc.b COL0,x
        and #$003F
        xba
        lsr a
        lsr a
        ldx.b CAM
        beq +
        ora #$1000
+        tay
.REPT 32 INDEX I
        lda.w MB+I*2,y
        and #$03FF
        asl a
        tax
        lda.b TQ
        sta.w CARIM,x
.ENDR
        rts
varre_tudo:
        ldx.b CAM
        lda.b COL0,x
        sta.b TX
        lda #33
        sta.b CNT
-       jsr confere
        inc.b TX
        dec.b CNT
        bne -
        rts

; prepara SRC/DST para (TX, linha TY): X = origem, Y = destino
inicia_coluna:
        lda.b TX
        and #$003F
        asl a
        sta.b CBS              ; coluna * 2 (origem)
        asl a
        asl a
        asl a
        asl a
        asl a
        ora.b CAMD
        sta.b CBD              ; base da coluna no mapa
        rts
; X/Y para a linha TY (0-63) da coluna preparada
posiciona:
        lda.b TY
        and #$0020
        lsr a
        lsr a
        lsr a                  ; 4 se metade de baixo
        sta.b R1
        lda.b TX
        and #$0040
        beq +
        lda #2
+       ora.b R1
        tax
        lda.b PGB,x
        sta.b R1
        lda.b TY
        and #$001F
        asl a
        sta.b R2
        ora.b CBD
        tay
        lda.b R2
        asl a
        asl a
        asl a
        asl a
        asl a
        asl a
        ora.b CBS
        ora.b R1
        tax
        rts

; desenha a coluna TX inteira (29 linhas)
coluna:
        jsr inicia_coluna
        ldx.b CAM
        lda.b LIN0,x
        lda.b TUDO
        lda.b R6
        and #$003F
        sta.b TY
        lda #29
        sta.b CNT
        jsr posiciona
-       stx.b SRC
        jsr celula
        dec.b CNT
        beq +
        inc.b TY
        lda.b TY
        and #$001F
        beq ++
        iny
        iny
        lda.b SRC
        clc
        adc #$0080
        tax
        bra -
++      jsr posiciona
        bra -
+       ; marca para envio
marca:  lda.b TX
        and #$003F
        ldy.b CAM
        beq +
        ora #$0040
+       tax
        lda.w SUJA,x
        and #$00FF
        bne +
        sep #$20
        inc.w SUJA,x
        txa
        ldx.b SUJN
        sta.w SUJL,x
        rep #$20
        inc.b SUJN
+       rts

; desenha a linha TY (33 colunas) e enfileira o envio
linha:
        ldx.b CAM
        lda.b COL0,x
        sta.b TX
        lda #33
        sta.b CNT
-       jsr inicia_coluna
        jsr posiciona
        stx.b SRC
        jsr celula
        inc.b TX
        dec.b CNT
        bne -
        ; junta a linha do mapa (64 colunas)
        lda.w LBN
        cmp #$0400
        bcs lin_cheia
        clc
        adc #LBUF
        sta.b PTR2
        lda.b TY
        and #$001F
        asl a
        ora.b CAMD
        tax
        ldy.b PTR2
        lda #64
        sta.b CNT
-       lda.w MB,x
        sta.w $0000,y
        iny
        iny
        txa
        clc
        adc #$0040
        tax
        dec.b CNT
        bne -
        lda.w LBN
        clc
        adc #$0080
        sta.w LBN
        lda.b TY
        and #$001F
        asl a
        asl a
        asl a
        asl a
        asl a
        ora #$7000
        ldy.b CAM
        beq +
        ora #$0800
+       sta.b R2
        lda.b PTR2
        sta.b R3
        lda #$0040
        sta.b R4
        jsr enfileira7E
        lda.b R2
        clc
        adc #$0400
        sta.b R2
        lda.b PTR2
        clc
        adc #$0040
        sta.b R3
        lda #$0040
        sta.b R4
        jmp enfileira7E
lin_cheia:
        rts

; confere a coluna TX: redesenha o que mudou; R7 <> 0 se achou diferenca
confere:
        jsr inicia_coluna
        lda.b R6
        and #$003F
        sta.b TY
        jsr posiciona
        lda.b TY               ; linhas ate a borda do mapa
        and #$001F
        eor #$001F
        inc a
        cmp #29
        bcc +
        lda #29
+       sta.b CNF
        jsr compara
        bcc fx923
        jmp conf_lento
fx923:
        lda #29
        sbc.b CNF              ; (carry = 0: tira 1 a mais)
        inc a
        beq +
        pha
        lda.b TY
        clc
        adc.b CNF
        and #$003F
        sta.b TY
        jsr posiciona
        pla
        jsr compara
        bcc fx939
        jmp conf_lento
fx939:
+       rts
; compara A (1-29) celulas de $41:X com SH+Y, de baixo para cima; carry = ha diferenca
compara:
        phx
        asl a
        tax
        lda.l $7F0000+cp_tab,x
        plx
        pha
        rts
.MACRO CPCEL                    ; 9 bytes
        lda.l $410000+(\1)*$80,x
        cmp.w SH+(\1)*2,y
        bne cp_dif
.ENDM
cp_a:
.REPT 14 INDEX I
        CPCEL 28-I
.ENDR
        bra cp_b
cp_dif: sec
        rts
cp_b:
.REPT 14 INDEX I
        CPCEL 14-I
.ENDR
        lda.l $410000,x
        cmp.w SH,y
        beq +
        sec
        rts
+       clc
        rts
cp_tab: .DW 0
.REPT 15 INDEX I
        .DW cp_b+(14-I)*9-1
.ENDR
.REPT 14 INDEX I
        .DW cp_a+(13-I)*9-1
.ENDR
conf_lento:
        lda.b R6
        and #$003F
        sta.b TY
        lda #29
        sta.b CNF
        stz.b CNFD
        jsr posiciona
-       lda.l $410000,x
        cmp.w SH,y
        bne cf_dif
        stx.b SRC
cf_vai: dec.b CNF
        beq cf_fim
        inc.b TY
        lda.b TY
        and #$001F
        beq ++
        iny
        iny
        lda.b SRC
        clc
        adc #$0080
        tax
        bra -
++      jsr posiciona
        bra -
cf_dif: stx.b SRC
        jsr celula
        inc.b CNFD
        inc.b R7
        bra cf_vai
cf_fim: lda.b CNFD
        beq +
        jmp marca
+       rts

; uma celula: X = origem em $41, Y = destino; preserva Y
celula:
        lda.l $410000,x
        sta.w SH,y
        and #$1FFF
        asl a
        ora.b CAML
        tax
        lda.l LUT,x
        beq cel_nova
cel_ok: sta.w MB,y
        and #$03FF
        asl a
        tax
        lda.b TQ
        sta.w CARIM,x
        rts
cel_nova:
        stx.b CHV              ; deslocamento na LUT
        phy
        jsr novo_tile
        ply
        cmp #$0000
        bne cel_ok
        ; sem espaco: tenta de novo na proxima varredura
        sta.w MB,y
        lda.w SH,y
        eor #$FFFF
        sta.w SH,y
        rts

; ---------------------------------------------------------------- tile novo: CHV = (palavra & $1FFF)*2 | camada; devolve palavra do mapa ou 0
novo_tile:
        lda.b CHV
        and #$3FFF
        lsr a
        sta.b W
        bit #$1000
        beq +
        and #$0FFF
        ora.b BANCO
+       sta.b COD
        tax
        lda.l VAZIO,x
        ldx.b CAM
        bne nt_fundo
        stz.b CLS
        and #$0001
        beq +
        lda #$2000             ; tile transparente = slot 0
        jmp nt_grava
nt_fundo:
        and #$0007
        sta.b CLS
        cmp #$0002
        bcc nt_cls             ; nao usa o pen 0
        lda.b W                ; cor do pen 0
        lsr a
        lsr a
        and #$07F0
        tax
        lda.l $430000,x
        and #$7FFF
        sta.b R1
        beq nt_cmpf
        ; ainda nao ha cor de fundo, ou a dona dela saiu da tela?
        ldy.w FDONO
        bmi nt_dono
        lda.w PALH+$80,y
        and.w PALH+$100,y
        and #$00FF
        cmp #$00FF
        bne nt_cmpf
nt_dono:
        txa
        lsr a
        lsr a
        lsr a
        lsr a
        sta.w FDONO
        jsr cor_fundo
nt_cmpf:
        lda.l $430000,x
        and #$7FFF
        cmp.w FCOR
        bne nt_difere
        txa
        lsr a
        lsr a
        lsr a
        lsr a
        tay
        sep #$20
        lda #1
        sta.w PFT,y
        rep #$20
        lda.b CLS
        and #$0001
        beq +
        lda #$0400             ; tile liso da cor de fundo = slot 0
        jmp nt_grava
+       stz.b CLS              ; pen 0 transparente mostra a cor certa
        bra nt_cls
nt_difere:
        sta.b R1
        lda.b CLS
        and #$0001
        beq nt_cls
        jsr solido
        bcc nt_cls
        rts
nt_cls: lda.b CLS
        and #$0006
        sta.b CLS
+       lda.b W
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        and #$007F
        ldx.b CAM
        beq +
        ora #$0080
        ldx.b CLS
        cpx #$0004
        bne +
        eor #$0180             ; chave propria para tiles com muito pen 0
+       sta.b PP
        tax
        lda.w PALH,x
        and #$00FF
        cmp #$00FF
        bne +
        jsr aloca_pal
+       sta.b MEIA
        jsr aloca_slot
        ldx.b SL
        bne +
        lda #$0000
        rts
+       sep #$20
        lda.b MEIA
        sta.w SLOTH,x
        rep #$20
        txa
        asl a
        asl a
        asl a
        asl a
        sta.b R2               ; endereco na VRAM
        lda #$0020
        sta.b R4
        ; origem na ROM
        lda.b COD
        asl a
        asl a
        asl a
        asl a
        asl a
        sta.b R3
        lda.b COD
        xba
        lsr a
        lsr a
        lsr a
        and #$0007
        clc
        adc #BTILES
        sta.b R1
        lda.b MEIA
        bit #$0080
        beq +
        jmp nt_remapa
+       lsr a
        bcc nt_par
        jmp nt_impar
nt_par:
        ldx.b CLS
        beq nt_dir
        asl a
        asl a                  ; metade*2 (metade par)
        tax
        lda.w HPEN,x
        bne nt_tapa
nt_dir: jsr enfileira
        jmp nt_mapa
nt_tapa:                        ; fundo em metade baixa: pen 0 vira o pen parecido
        asl a
        tax
        lda.l $7F0000+tp_01,x
        sta.b DM
        lda.l $7F0000+tp_2,x
        sta.b DK
        jsr aponta
        ldx.b CBUF
        ldy #$0010
-       lda [PTR],y
        and #$00FF
        sta.b R1
        lda [PTR2],y
        sta.b R3
        xba
        ora.b R3
        ora.b R1
        eor #$FFFF
        and #$00FF
        sta.b DT               ; pontos com pen 0
        and.b DK
        ora.b R1
        sta.w $0010,x
        lda.b DT
        xba
        ora.b DT
        and.b DM
        ora.b R3
        sta.w $0000,x
        inx
        inx
        iny
        iny
        cpy #$0020
        bne -
        lda.b CBUF
        sta.b R3
        clc
        adc #$0020
        sta.b CBUF
        jsr enfileira7E
        jmp nt_mapa
tp_01:  .DW 0, $00FF, $FF00, $FFFF, 0, $00FF, $FF00, $FFFF
tp_2:   .DW 0, 0, 0, 0, $00FF, $00FF, $00FF, $00FF
aponta: sep #$20
        lda.b R1
        sta.b PTR+2
        sta.b PTR2+2
        rep #$20
        lda.b R3
        sta.b PTR
        sec
        sbc #$0010
        sta.b PTR2
        bcs apt_f
        dec.b PTR2+2           ; (so o byte baixo importa)
apt_f:  rts
nt_impar:                       ; metade de cima da subpaleta: plano 3 ligado
        jsr aponta
        ldx.b CBUF
        ldy #$0000
-       lda [PTR],y
        sta.w $0000,x
        inx
        inx
        iny
        iny
        cpy #$0010
        bne -
        lda.b CLS
        bne nt_opaco
-       lda [PTR],y        ; plano 2
        and #$00FF
        sta.b R1
        ora [PTR2],y           ; planos 0 e 1
        sta.b R3
        xba
        ora.b R3
        and #$00FF
        xba
        ora.b R1
        sta.w $0000,x
        inx
        inx
        iny
        iny
        cpy #$0020
        bne -
        bra +
nt_opaco:
-       lda [PTR],y
        ora #$FF00
        sta.w $0000,x
        inx
        inx
        iny
        iny
        cpy #$0020
        bne -
+       lda.b CBUF
        sta.b R3
        stx.b CBUF
        jsr enfileira7E
nt_mapa:
        lda.b MEIA
        lsr a
        inc a
        inc a
        xba
        asl a
        asl a
        ora.b SL
        ldx.b CAM
        bne nt_grava
        ora #$2000
nt_grava:
        ldx.b CHV
        sta.l LUT,x
        rts

; slot de VRAM para um tile -> SL (0 = nao ha)
aloca_slot:
        stz.b SL
        lda.b CBUF
        cmp #$FE00
        bcs as_cheio
        lda.b QN
        cmp #$0580
        bcc as_ok
as_cheio:
        lda.b BRANCO
        beq as_fim
        phy
        jsr descarrega
        ply
        lda #TBUF
        sta.b CBUF
as_ok:  lda.b SLN
        cmp #NSLOT
        bcs as_relogio
        inc.b SLN
        sta.b SL
as_chv: asl a
        tax
        lda.b CHV
        sta.w CHAVES,x
as_fim: rts
as_relogio:
        ldy #NSLOT
        lda.b PONT
        asl a
        tax
-       inx
        inx
        cpx #NSLOT*2
        bcc +
        ldx #2
+       lda.b TQ
        sec
        sbc.w CARIM,x
        cmp #40
        bcs +
        dey
        bne -
        txa
        lsr a
        sta.b PONT
        rts
+       txa
        lsr a
        sta.b PONT
        sta.b SL
        tay
        jsr esquece_slot
        lda.b SL
        bra as_chv

; ---------------------------------------------------------------- fila de DMA: R2 = VRAM, R3 = origem, R1 = banco, R4 = tamanho
enfileira7E:
        lda #$007E
        sta.b R1
enfileira:
        ldx.b QN
        beq en_novo
        ; continua o pedido anterior?
        lda.w FILA-4,x
        cmp.b R1
        bne en_novo
        lda.w FILA-2,x
        bmi en_novo
        bit.b R4
        bmi en_novo
        lsr a
        clc
        adc.w FILA-8,x
        cmp.b R2
        bne en_novo
        lda.w FILA-2,x
        clc
        adc.w FILA-6,x
        beq en_novo
        cmp.b R3
        bne en_novo
        lda.w FILA-2,x
        clc
        adc.b R4
        cmp #$0801
        bcs en_novo
        sta.w FILA-2,x
        rts
en_novo:
        cpx #$0800
        bcs en_fim
        lda.b R2
        sta.w FILA,x
        lda.b R3
        sta.w FILA+2,x
        lda.b R1
        sta.w FILA+4,x
        lda.b R4
        sta.w FILA+6,x
        txa
        clc
        adc #$0008
        sta.b QN
en_fim: rts

; colunas alteradas -> fila
envia_colunas:
-       ldx.b SUJN
        beq en_fim
        lda.b QN
        cmp #$0800
        bcs en_fim
        dex
        stx.b SUJN
        lda.w SUJL,x
        and #$00FF
        tay
        sep #$20
        lda #0
        sta.w SUJA,y
        rep #$20
        tya
        and #$001F
        ora #$7000
        sta.b R2
        tya
        and #$0020
        asl a
        asl a
        asl a
        asl a
        asl a                  ; +$400
        ora.b R2
        sta.b R2
        tya
        and #$0040
        asl a
        asl a
        asl a
        asl a
        asl a                  ; +$800
        ora.b R2
        sta.b R2
        tya
        asl a
        asl a
        asl a
        asl a
        asl a
        asl a
        clc
        adc #MB
        sta.b R3
        lda #$8040
        sta.b R4
        jsr enfileira7E
        jmp -

; ================================================================ paletas dos planos
; PP = paleta S16 | $80 no fundo; devolve A = metade (0-11)
aloca_pal:
        lda.b PP
        and #$007F
        asl a
        asl a
        asl a
        asl a
        tax                    ; X = cores em $43
        ; chave de tile com pouco pen 0 serve para a de muito se estiver em metade alta (e vice-versa pela comparacao)
        ldy #$0000             ; Y = metade * 2
ap_l:   lda.w HUSO,y
        beq ap_prox
        phy
        tya
        asl a
        asl a
        asl a
        tay
        lda.l $430002,x
        cmp.w HC+2,y
        bne ap_nao
        lda.l $430004,x
        cmp.w HC+4,y
        bne ap_nao
        lda.l $430006,x
        cmp.w HC+6,y
        bne ap_nao
        lda.l $430008,x
        cmp.w HC+8,y
        bne ap_nao
        lda.l $43000A,x
        cmp.w HC+10,y
        bne ap_nao
        lda.l $43000C,x
        cmp.w HC+12,y
        bne ap_nao
        lda.l $43000E,x
        cmp.w HC+14,y
        bne ap_nao
        lda.b CLS
        beq ap_serve           ; pen 0 nao aparece
        lda.l $430000,x
        cmp.w HC,y
        bne ap_nao
        lda.b CLS
        cmp #$0004
        bne ap_serve
        tya
        and #$0010
        beq ap_nao             ; muito pen 0: so metade alta
ap_serve:
        pla
        lsr a
        ldx.b PP
        sep #$20
        sta.w PALH,x
        rep #$20
        rts
ap_nao: ply
ap_prox:
        iny
        iny
        cpy #$0018
        bne ap_l
        ; escolhe uma metade livre
        jsr escolhe
        bcc fx1502
        jmp ap_usa
fx1502:
        phx
        jsr libera_metade
        plx
        bcc +
        jsr escolhe
        bcc fx1510
        jmp ap_usa
fx1510:
+       jsr aproxima           ; nao ha: cada cor vira a mais proxima de uma subpaleta
        ldx.b PP
        sep #$20
        sta.w PALH,x
        rep #$20
        rts
escolhe:
        lda.b CLS
        cmp #$0004
        bne +
        ldy #$0002             ; muito pen 0 colorido: metades altas primeiro
        jsr ap_livre
        bcs ++
        ldy #$0000
        jmp ap_livre
+       ldy #$0000
        jsr ap_livre
        bcs ++
        ldy #$0002
        jmp ap_livre
++      rts
; cor de fundo = pen 0 da paleta em $43:X
cor_fundo:
        lda.l $430000,x
        and #$7FFF
        sta.w FCOR
        lda.l $430000,x
        jsr cor
        sta.w CGBUF
        inc.b CGSUJO
        rts
; tile liso com a cor R1 (diferente do fundo): usa a cor carregada mais proxima; carry = feito, A = palavra do mapa
solido: lda #$7FFF
        sta.b DM
        ldy #$0000
so_l:   tya                    ; metade em uso?
        lsr a
        lsr a
        lsr a
        and #$001E
        tax
        lda.w HUSO,x
        beq so_prox
        tya
        and #$001E
        beq so_prox            ; pen 0 de metade baixa e' transparente
        lda.w HC,y
        sta.b R2
        jsr dcor
        cmp.b DM
        bcs so_prox
        sta.b DM
        sty.b MELH
so_prox:
        iny
        iny
        cpy #$00C0
        bcc so_l
        lda.b DM
        bpl +
-       clc
        rts
+       cmp #$7FFF
        beq -
        lda.b MELH
        lsr a
        lsr a
        lsr a
        lsr a
        sta.b MEIA
        jsr aloca_slot
        ldx.b SL
        bne +
        lda #$0000
        sec
        rts
+       sep #$20
        lda.b MEIA
        sta.w SLOTH,x
        rep #$20
        txa
        asl a
        asl a
        asl a
        asl a
        sta.b R2
        lda #$0020
        sta.b R4
        lda.b MELH
        and #$000E
        tax
        lda.l $7F0000+tp_01,x
        sta.b DM
        lda.l $7F0000+tp_2,x
        sta.b DK
        lda.b MEIA
        lsr a
        bcc +
        lda.b DK
        ora #$FF00
        sta.b DK
+       ldx.b CBUF
        stx.b R3
        ldy #$0008
-       lda.b DM
        sta.w $0000,x
        lda.b DK
        sta.w $0010,x
        inx
        inx
        dey
        bne -
        lda.b CBUF
        clc
        adc #$0020
        sta.b CBUF
        jsr enfileira7E
        jsr nt_mapa
        sec
        rts
; distancia entre as cores S16 R1 e R2 -> A
dcor:   lda.b R1
        and #$0F00
        sta.b R3
        lda.b R2
        and #$0F00
        sec
        sbc.b R3
        bpl +
        eor #$FFFF
        inc a
+       xba
        pha
        lda.b R1
        and #$00F0
        sta.b R3
        lda.b R2
        and #$00F0
        sec
        sbc.b R3
        bpl +
        eor #$FFFF
        inc a
+       lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc $01,s
        sta $01,s
        lda.b R1
        and #$000F
        sta.b R3
        lda.b R2
        and #$000F
        sec
        sbc.b R3
        bpl +
        eor #$FFFF
        inc a
+       clc
        adc $01,s
        sta $01,s
        pla
        rts
; paleta de $43:X aproximada pela melhor subpaleta -> A = $80 + indice
aproxima:
        stx.b PTR2             ; (rascunho: cores de origem)
        ldy #$0000
-       lda.w APS,y
        bmi +
        iny
        iny
        cpy #NAPX*2
        bcc -
        ldy #$0000             ; todas ocupadas: divide a primeira
        tya
        ora #$0080
        rts
+       sty.b MELH
        inc.w APRX
        lda.b TQ
        sta.w APTQ
        lda #$7FFF
        sta.b DM
        stz.b DK               ; subpaleta * 32
ax_s:   stz.b DS
        ldx.b PTR2
        lda #7
        sta.b DT
-       inx
        inx
        lda.l $430000,x
        sta.b R1
        jsr mais_perto
        clc
        adc.b DS
        cmp.b DM
        bcs ax_prox            ; ja passou da melhor
        sta.b DS
        dec.b DT
        bne -
        sta.b DM
        ldy.b MELH
        lda.b DK
        sta.w APS,y
ax_prox:
        lda.b DK
        clc
        adc #$0020
        sta.b DK
        cmp #$00C0
        bcc ax_s
        ; mapa das 8 cores
        ldy.b MELH
        lda.w APS,y
        sta.b DK
        ldx.b PTR2
        stz.b DT
-       lda.l $430000,x
        sta.b R1
        jsr mais_perto
        phx
        lda.b MELH
        asl a
        asl a
        ora.b DT
        tax
        lda.b DX
        sep #$20
        sta.w APT,x
        rep #$20
        plx
        inx
        inx
        inc.b DT
        lda.b DT
        cmp #8
        bne -
        ldy.b MELH             ; APS passa a guardar 0-5
        lda.w APS,y
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        sta.w APS,y
        tya
        lsr a
        ora #$0080
        rts
; cor de HC mais proxima de R1 na subpaleta DK/32: A = distancia, DX = pen
mais_perto:
        phx
        lda #$7FFF
        sta.b DY
        ldy.b DK
-       iny
        iny
        tya
        lsr a
        lsr a
        lsr a
        and #$001E
        tax
        lda.w HUSO,x
        beq +
        lda.w HC,y
        sta.b R2
        jsr dcor
        cmp.b DY
        bcs +
        sta.b DY
        tya
        lsr a
        and #$000F
        sta.b DX
+       tya
        and #$001E
        cmp #$001E
        bne -
        lda.b DY
        plx
        rts
; tile com paleta aproximada: MEIA = $80 + indice, R1:R3 = origem, R2 = VRAM
nt_remapa:
        jsr aponta
        lda.b MEIA
        and #$007F
        pha
        asl a
        tay
        lda.w APS,y
        asl a
        sta.b MEIA             ; subpaleta * 2
        pla
        asl a
        asl a
        asl a
        tay
        ldx #$0000
-       lda.w APT,y
        and #$000F
        cpx #$0000
        bne +
        cmp #$0000
        beq +
        pha
        lda.b CLS
        cmp #$0001
        pla
        bcs +
        lda #$0000             ; pen 0 transparente
+       pha
        and #$0003
        phx
        asl a
        tax
        lda.l $7F0000+tp_01,x
        plx
        sta.w RMA,x
        lda $01,s
        and #$0004
        beq +
        lda #$00FF
+       sta.w RMB,x
        pla
        and #$0008
        beq +
        lda.w RMB,x
        ora #$FF00
        sta.w RMB,x
+       iny
        inx
        inx
        cpx #$0010
        bne -
        ldx.b CBUF
        ldy #$0010
nr_lin: lda [PTR2],y           ; planos 0 e 1
        pha
        and #$00FF
        sta.w RMQ+2
        xba
        ora.w RMQ+2
        sta.w RMQ+2
        eor #$FFFF
        sta.w RMQ
        pla
        xba
        and #$00FF
        sta.w RMQ+6
        xba
        ora.w RMQ+6
        sta.w RMQ+6
        eor #$FFFF
        sta.w RMQ+4
        lda [PTR],y            ; plano 2
        and #$00FF
        sta.w RMQ+10
        xba
        ora.w RMQ+10
        sta.w RMQ+10
        eor #$FFFF
        sta.w RMQ+8
        stz.w RMO
        stz.w RMO+2
.REPT 8 INDEX V
        lda.w RMQ+(V&1)*2
        and.w RMQ+4+(V&2)
        and.w RMQ+8+(V&4)/2
        beq +
        sta.w RMT
        and.w RMA+V*2
        ora.w RMO
        sta.w RMO
        lda.w RMT
        and.w RMB+V*2
        ora.w RMO+2
        sta.w RMO+2
+
.ENDR
        lda.w RMO
        sta.w $0000,x
        lda.w RMO+2
        sta.w $0010,x
        inx
        inx
        iny
        iny
        cpy #$0020
        beq +
        jmp nr_lin
+       lda.b CBUF
        sta.b R3
        clc
        adc #$0020
        sta.b CBUF
        jsr enfileira7E
        jmp nt_mapa
; paletas que dividiam a metade (ou a cor de fundo) e deixaram de ser iguais; carry = precisa redesenhar
diverge:
        lda #$0043
        sta.b PTR+2
        sta.b PTR2+2
        lda #32
        sta.b DK
        ldy.w DVP
dv_l:   lda.w PALH,y
        and #$00FF
        cmp #$0080
        bcs dv_ok              ; sem metade ou aproximada
        jsr dv_testa
        bcc dv_ok
        sty.w DVP
        inc.w DVN
        lda.w DVN
        cmp #6
        bcs dv_age
        clc
        rts
dv_ok:  stz.w DVN
        iny
        cpy #$0180
        bcc +
        ldy #$0000
+       dec.b DK
        bne dv_l
        sty.w DVP
        clc
        rts
dv_age: ldy #$0000             ; trata todas as divergentes de uma vez
-       lda.w PALH,y
        and #$00FF
        cmp #$0080
        bcs +
        jsr dv_testa
        bcc +
        jsr esquece_paleta
+       iny
        cpy #$0180
        bcc -
        stz.w DVN
        sec
        rts
; chave Y com metade A: carry = divergiu
dv_testa:
        asl a
        tax
        tya
        and #$007F
        sta.b R1
        asl a
        asl a
        asl a
        asl a
        sta.b PTR
        lda.w HDONO,x
        and #$007F
        cmp.b R1
        beq dv_fundo
        asl a
        asl a
        asl a
        asl a
        sta.b PTR2
        phy
        ldy #$000E
-       lda [PTR],y
        cmp [PTR2],y
        bne dv_dif
        dey
        dey
        bne -
        ply
dv_fundo:
        ldx.b R1
        lda.w PFT,x
        and #$00FF
        beq +
        lda [PTR]
        and #$7FFF
        cmp.w FCOR
        beq +
        sec
        rts
+       clc
        rts
dv_dif: ply
        sec
        rts
esquece_paleta:
        phy
        ldx.b R1
        sep #$20
        lda #$00
        sta.w PFT,x
        lda #$FF
        sta.w PALH,x
        sta.w PALH+$80,x
        sta.w PALH+$100,x
        rep #$20
        txa
        xba
        lsr a
        tax
        ldy #64
        lda #$0000
-       sta.l LUT,x
        sta.l LUT+$4000,x
        inx
        inx
        dey
        bne -
        ply
        rts
; de tempos em tempos tenta dar cores exatas as paletas aproximadas; carry = precisa redesenhar
revisa: lda.w APRX
        beq rv_nao
        lda.b TQ
        sec
        sbc.w APTQ
        cmp #96
        bcc rv_nao
        lda.b TQ
        sta.w APTQ
        jsr libera_metade
        bcs +
        lda.w APMUD
        beq rv_nao
+       stz.w APMUD
        ldy #1                 ; esquece os tiles aproximados
-       cpy.b SLN
        bcs +
        lda.w SLOTH,y
        and #$0080
        beq ++
        jsr esquece_slot
        lda.b TQ
        sec
        sbc #100
        sta.w CARIM,x
++      iny
        bra -
+       ldx #$017F
        sep #$20
-       lda.w PALH,x
        bpl +
        lda #$FF
        sta.w PALH,x
+       dex
        bpl -
        rep #$20
        ldx #NAPX*2-2
        lda #$FFFF
-       sta.w APS,x
        dex
        dex
        bpl -
        stz.w APRX
        sec
        rts
rv_nao: clc
        rts
ap_usa: ; Y = metade * 2
        lda #1
        sta.w HUSO,y
        lda.b PP
        sta.w HDONO,y
        phy
        jsr copia_metade
        pla
        lsr a
        ldx.b PP
        sep #$20
        sta.w PALH,x
        rep #$20
        rts
ap_livre:                       ; procura a partir de Y, de 4 em 4; carry = achou
-       lda.w HUSO,y
        beq +
        tya
        clc
        adc #$0004
        tay
        cpy #$0018
        bcc -
        clc
        rts
+       sec
        rts

; copia as 8 cores de $43:X para a metade Y/2 (HC e CGRAM)
copia_metade:
        tya
        and #$0002
        asl a
        asl a
        asl a
        sta.b R1               ; +16 se metade alta
        tya
        and #$001C
        asl a
        asl a
        asl a                  ; subpaleta * 32
        ora.b R1
        clc
        adc #CGBUF+64
        sta.b R2
        tya
        asl a
        asl a
        asl a
        clc
        adc #HC
        tay
        lda #8
        sta.b R3
-       lda.l $430000,x
        sta.w $0000,y
        jsr cor
        phx
        ldx.b R2
        sta.w $0000,x
        plx
        inc.b R2
        inc.b R2
        inx
        inx
        iny
        iny
        dec.b R3
        bne -
        inc.b CGSUJO
        ; pen mais parecido com o 0, para o fundo em metade baixa (la o pen 0 seria transparente)
        tya
        sec
        sbc #HC+16
        tay                    ; Y = metade*16
        lsr a
        lsr a
        lsr a
        tax
        stz.w HPEN,x
        lda #$7FFF
        sta.b DM
        lda #7
        sta.b DK
        iny
        iny
-       lda.w HC,y
        sta.b R1
        phy
        tya
        and #$FFF0
        tay
        lda.w HC,y
        sta.b R2
        ply
        jsr dcor
        sta.b DS
        lda.b DS
        cmp.b DM
        bcs +
        sta.b DM
        tya                    ; pen = (Y & 15) / 2
        and #$000F
        lsr a
        sta.w HPEN,x
+       iny
        iny
        dec.b DK
        bne -
        rts

; cor S16 (xBGRbbbbggggrrrr) -> SNES; usa R1
cor:    sta.b R1
        and #$000F
        asl a
        pha
        lda.b R1
        and #$00F0
        asl a
        asl a
        ora $01,s
        sta $01,s
        lda.b R1
        and #$0F00
        asl a
        asl a
        asl a
        ora $01,s
        sta $01,s
        lda.b R1
        and #$4000
        lsr a
        lsr a
        lsr a
        lsr a
        ora $01,s
        sta $01,s
        lda.b R1
        and #$3000
        xba
        lsr a
        lsr a
        lsr a
        lsr a                  ; bit 0 = R, bit 1 = G
        lsr a
        bcc +
        pha
        lda $03,s
        ora #$0001
        sta $03,s
        pla
+       lsr a
        bcc +
        lda $01,s
        ora #$0020
        sta $01,s
+       pla
        rts

; desocupa uma metade que nao aparece ha algum tempo -> Y = metade*2, carry = conseguiu
libera_metade:
        jsr carimba_tudo       ; tudo que esta a vista fica com o carimbo de agora
        ldx #$0016
-       stz.w USO,x
        dex
        dex
        bpl -
        ldy #1
-       cpy.b SLN
        bcs +
        tya
        asl a
        tax
        lda.w CARIM,x
        cmp.b TQ
        bne ++
        lda.w SLOTH,y
        bit #$0080
        bne +++
        and #$00FF
        asl a
        tax
        lda #1
        sta.w USO,x
        bra ++
+++     and #$007F
        asl a
        tax
        lda.w APS,x
        bmi ++
        asl a
        asl a
        tax
        lda #1
        sta.w USO,x
        sta.w USO+2,x
++      iny
        bra -
        ; libera todas as que nao estao a vista
+       stz.b MELH
        ldy #$0000
lm_l:   lda.w USO,y
        bne lm_prox
        lda.w HUSO,y
        beq lm_prox
        ; (aproximados que dependiam dela nao estao a vista: caem na proxima revisao)
        lda #$0000
        sta.w HUSO,y
        inc.b MELH
        phy
        jsr limpa_metade
        ply
lm_prox:
        iny
        iny
        cpy #$0018
        bne lm_l
        lda.b MELH
        beq +
        sec
        rts
+       clc
        rts
; apaga paletas e tiles que usavam a metade Y/2
limpa_metade:
        tya
        lsr a
        sta.b LBM
        ldy #1
-       cpy.b SLN
        bcs +
        lda.w SLOTH,y
        and #$00FF
        cmp.b LBM
        bne ++
        jsr esquece_slot
        lda.b TQ
        sec
        sbc #100
        sta.w CARIM,x
++      iny
        bra -
+       ldx #$017F
        sep #$20
-       lda.w PALH,x
        cmp.b LBM
        bne +
        lda #$FF
        sta.w PALH,x
+       dex
        bpl -
        rep #$20
        rts
; tira o slot Y da LUT, se ela ainda aponta para ele; devolve X = slot*2
esquece_slot:
        sty.b R1
        tya
        asl a
        tax
        phx
        lda.w CHAVES,x
        tax
        lda.l LUT,x
        and #$03FF
        cmp.b R1
        bne +
        lda #$0000
        sta.l LUT,x
+       plx
        rts
carimba_tudo:
        lda.b CAM
        pha
        lda.b CARC
        pha
        stz.b CAM
--      stz.b CARC
-       jsr carimba_col
        inc.b CARC
        lda.b CARC
        cmp #33
        bne -
        lda.b CAM
        bne +
        lda #2
        sta.b CAM
        bra --
+       pla
        sta.b CARC
        pla
        sta.b CAM
        rts

; acompanha mudancas de cor
paletas:
        lda.w FDONO            ; a cor de fundo mudou?
        bmi +
        asl a
        asl a
        asl a
        asl a
        tax
        lda.l $430000,x
        and #$7FFF
        cmp.w FCOR
        beq +
        jsr cor_fundo
+       ldy.b PLI              ; 4 das 12 metades por quadro
        lda #4
        sta.b CNB
pl_l:   lda.w HUSO,y
        beq pl_prox
        lda.w HDONO,y
        and #$007F
        asl a
        asl a
        asl a
        asl a
        tax
        phy
        tya
        asl a
        asl a
        asl a
        tay
        lda.l $430002,x
        cmp.w HC+2,y
        bne pl_dif
        lda.l $430004,x
        cmp.w HC+4,y
        bne pl_dif
        lda.l $430006,x
        cmp.w HC+6,y
        bne pl_dif
        lda.l $430008,x
        cmp.w HC+8,y
        bne pl_dif
        lda.l $43000A,x
        cmp.w HC+10,y
        bne pl_dif
        lda.l $43000C,x
        cmp.w HC+12,y
        bne pl_dif
        lda.l $43000E,x
        cmp.w HC+14,y
        bne pl_dif
        lda.l $430000,x
        cmp.w HC,y
        beq pl_igual
pl_dif: ply
        phy
        inc.w APMUD
        jsr copia_metade
pl_igual:
        ply
pl_prox:
        iny
        iny
        cpy #$0018
        bcc +
        ldy #$0000
+       dec.b CNB
        bne pl_l
        sty.b PLI
        ; paletas de sprite: duas por quadro
        lda.b TQ
        and #$0003
        asl a
        asl a
        sta.b R5
        jsr pal_sprite
        inc.b R5
        inc.b R5
pal_sprite:                     ; R5 = indice*2
        ldx.b R5
        lda.w SPAL,x
        bmi +
        jsr copia_pal_sprite
+       rts

; paleta S16 A -> paleta de sprite R5/2 (so o que mudou)
copia_pal_sprite:
        xba
        lsr a
        lsr a
        lsr a
        ora #$0800
        inc a
        inc a
        tax                    ; pen 1
        lda.b R5
        asl a
        asl a
        asl a
        asl a
        inc a
        inc a
        tay
        lda #14
        sta.b R3
-       lda.l $430000,x
        cmp.w SRAW,y
        beq +
        sta.w SRAW,y
        jsr cor
        sta.w CGBUF+256,y
        inc.b CGSUJO
+       inx
        inx
        iny
        iny
        dec.b R3
        bne -
        rts

; ================================================================ sprites
zera_sprites:
        ldx #$0000
        lda #$0000
-       sta.w FCACHE,x
        inx
        inx
        cpx #$049A
        bcc -
        ldx #$0000
-       stz.w SCACHE,x
        txa
        clc
        adc #$0020
        tax
        cpx #$0800
        bne -
        lda #64
        sta.b NLIV
        ldx #$0000
        sep #$20
-       txa
        sta.w LIVRES,x
        inx
        cpx #64
        bne -
        rep #$20
        lda #$FFFF
        ldx #$000E
-       sta.w SPAL,x
        dex
        dex
        bpl -
        rts

sprites:
        ; tabela alta = 0, resto fora da tela
        ldx #$001E
-       stz.w OAMB+512,x
        dex
        dex
        bpl -
        stz.b NOAM
        stz.b SPE
sp_l:   ldx.b SPE
        lda.w LSPR+$04,x
        bpl +
        jmp sp_fim
+       bit #$4000
        beq +
        jmp sp_prox
+       lda.w LSPR+$0C,x        ; quadro
        beq ++
        cmp #NQUAD
        bcc +
++      jmp sp_prox
+       sta.b R6
        asl a
        tax
        lda.l SPRIDX,x
        bne +
        jmp sp_prox
+       sta.b REGP
        ldx.b SPE
        lda.w LSPR+$00,x        ; fundo<<8 | topo
        sta.b R1
        and #$00FF
        sta.b SPY
        lda.b R1
        xba
        and #$00FF
        sec
        sbc.b SPY
        beq ++
        bcs +
++      jmp sp_prox
+       lda.b SPY
        bne +
        ; cortado em cima: topo = fundo - altura
        phx
        ldx.b REGP
        lda.b R1
        xba
        and #$00FF
        sec
        sbc.l SPRREG+4,x
        sta.b SPY
        plx
+       lda.w LSPR+$02,x
        and #$01FF
        sec
        sbc #$00B8
        sec
        sbc.b VX
        sta.b SPX
        ; atributos
        lda.w LSPR+$08,x
        and #$003F
        jsr aloca_pal_sprite
        sta.b SPA              ; paleta << 9
        ldx.b SPE
        lda.w LSPR+$08,x
        and #$00C0
        cmp #$0080
        bcc +
        lda #$3000
        bra ++
+       cmp #$0040
        bne ++
        lda #$2000
++      ora.b SPA
        sta.b SPA
        lda.w LSPR+$04,x
        and #$0100
        beq +
        lda.b SPA
        ora #$4000
        sta.b SPA
+       lda.w LSPR+$04,x
        and #$0080
        beq +
        lda.b SPA
        ora #$8000
        sta.b SPA
+       jsr garante_quadro     ; Y = entrada na SCACHE
        bcs +
        jmp sp_prox
+       tya
        asl a
        clc
        adc #UNT
        sta.b R7               ; lista de tiles das unidades
        ldx.b REGP
        lda.l SPRREG,x
        and #$00FF
        sta.b CNT
        lda.l SPRREG+2,x       ; largura
        sec
        sbc #16
        clc
        adc.b SPX
        sta.b R3               ; base espelhada
        lda.l SPRREG+4,x
        sec
        sbc #16
        clc
        adc.b SPY
        sta.b R4
        txa
        clc
        adc #$0008
        tax
        ; inteiro dentro da tela?
        lda.b SPX
        cmp #15
        bcc sp_lento
        lda.b SPY
        cmp #16
        bcc sp_lento
        lda.b R3
        cmp #241
        bcs sp_lento
        lda.b R4
        cmp #225
        bcs sp_lento
        lda.b CNT
        asl a
        asl a
        adc.b NOAM
        cmp #$01FD
        bcs sp_lento
        jmp sp_rapido
sp_lento:
        stz.b R5               ; paridade da celula
        ldy.b NOAM
sp_cel: lda.l SPRREG,x         ; desfaz P = dx + 256*dy
        clc
        adc #$1010
        pha
        and #$00FF
        sec
        sbc #$0010
        sta.b DX
        pla
        xba
        and #$00FF
        sec
        sbc #$0010
        sta.b DY
        bit.b SPA
        bvc +
        lda.b R3
        sec
        sbc.b DX
        bra ++
+       lda.b SPX
        clc
        adc.b DX
++      sta.b R1
        cmp #$0100
        bcc +
        cmp #$FFF1
        bcc sp_fora
+       bit.b SPA
        bpl +
        lda.b R4
        sec
        sbc.b DY
        bra ++
+       lda.b SPY
        clc
        adc.b DY
++      cmp #$00E0
        bcc +
        cmp #$FFF1
        bcc sp_fora
+       dec a                  ; OAM: linha - 1
        and #$00FF
        xba
        sta.b R2
        lda.b R1
        and #$00FF
        ora.b R2
        sta.w OAMB,y
        lda.b R1
        bpl +
        jsr sp_nono
+       lda.b (R7)
        ora.b R5
        ora.b SPA
        sta.w OAMB+2,y
        iny
        iny
        iny
        iny
        cpy #$0200
        bcs sp_cheio
sp_fora:
        lda.b R5
        eor #$0002
        sta.b R5
        bne +
        inc.b R7
        inc.b R7
+       inx
        inx
        inx
        inx
        dec.b CNT
        beq +
        jmp sp_cel
+        sty.b NOAM
sp_prox:
        lda.b SPE
        clc
        adc #$0010
        sta.b SPE
        cmp #$0800
        bcs sp_fim
        jmp sp_l
sp_cheio:
        sty.b NOAM
sp_fim: ldy.b NOAM
        lda #$F0F0
-       cpy #$0200
        bcs +
        sta.w OAMB,y
        iny
        iny
        iny
        iny
        bra -
+       rts
; sprite sem corte: OAM = base +- (P ou Q); a base soma x e 256*(y-1)
.MACRO SPPAR                    ; \1 = deslocamento da tabela (0 = P, 2 = Q)
-       lda.b BASE
        clc
        adc.l SPRREG+\1,x
        sta.w OAMB,y
        lda.b BASE
        clc
        adc.l SPRREG+4+\1,x
        sta.w OAMB+4,y
        txa
        clc
        adc #$0008
        tax
        tya
        adc #$0008
        tay
        dec.b CNB
        bne -
        jmp sp_tiles
.ENDM
.MACRO SPPARN
-       lda.b BASE
        sec
        sbc.l SPRREG+\1,x
        sta.w OAMB,y
        lda.b BASE
        sec
        sbc.l SPRREG+4+\1,x
        sta.w OAMB+4,y
        txa
        clc
        adc #$0008
        tax
        tya
        adc #$0008
        tay
        dec.b CNB
        bne -
        jmp sp_tiles
.ENDM
sp_rapido:
        lda.b CNT
        inc a
        lsr a
        sta.b CNB              ; pares de celulas
        sta.b DX
        ldy.b NOAM
        bit.b SPA
        bmi sr_v
        lda.b SPY
        dec a
        bra +
sr_v:   lda.b R4
        dec a
+       xba
        and #$FF00
        clc
        bit.b SPA
        bvc +
        adc.b R3
        sta.b BASE
        bit.b SPA
        bmi sr_hv
        SPPAR 2
sr_hv:  SPPARN 0
+       adc.b SPX
        sta.b BASE
        bit.b SPA
        bpl +
        SPPARN 2
+       SPPAR 0
sp_tiles:
        ldy.b NOAM
        ldx.b R7
-       lda.w $0000,x
        ora.b SPA
        sta.w OAMB+2,y
        ora #$0002
        sta.w OAMB+6,y
        inx
        inx
        tya
        clc
        adc #$0008
        tay
        dec.b DX
        bne -
        lda.b CNT              ; numero impar: a ultima posicao nao vale
        asl a
        asl a
        adc.b NOAM
        sta.b NOAM
        jmp sp_prox
sp_nono:                        ; liga o bit 8 de x da entrada Y
        phx
        tya
        lsr a
        lsr a
        sta.b R2
        and #$0003
        tax
        lda.l $7F0000+nono,x
        and #$00FF
        sta.b W
        lda.b R2
        lsr a
        lsr a
        tax
        lda.w OAMB+512,x
        ora.b W
        sta.w OAMB+512,x
        plx
        rts
nono:   .DB $01, $04, $10, $40

; paleta S16 A (0-63) -> A = paleta do SNES << 9
aloca_pal_sprite:
        sta.b R1
        ldx #$000E
-       cmp.w SPAL,x
        beq aps_ok
        dex
        dex
        bpl -
        ; a mais antiga
        ldy #$0000
        lda #$0000
        sta.b R2
        ldx #$000E
-       lda.w SPAL,x
        bmi aps_acha
        lda.b TQ
        sec
        sbc.w SPALT,x
        cmp.b R2
        bcc +
        sta.b R2
        txy
+       dex
        dex
        bpl -
        tyx
aps_acha:
        lda.b R1
        sta.w SPAL,x
        phx
        stx.b R5
        jsr copia_pal_sprite
        plx
aps_ok: lda.b TQ
        sta.w SPALT,x
        txa
        xba
        rts

; quadro R6 (registro REGP) na VRAM -> Y = entrada; carry = conseguiu
garante_quadro:
        ldx.b R6
        lda.w FCACHE,x
        and #$00FF
        beq gq_novo
        dec a
        xba
        lsr a
        lsr a
        lsr a
        tay
        lda.b TQ
        sta.w SCACHE+2,y
        sec
        rts
gq_novo:
        ldx.b REGP
        lda.l SPRREG+1,x
        and #$00FF
        sta.b R1               ; unidades necessarias
        asl a
        asl a
        asl a
        asl a
        adc.b QN               ; a fila comporta?
        cmp #$0501
        bcc gq_t
        lda.b BRANCO
        beq gq_falha
        jsr descarrega
        ; entrada vazia (ou libera ate ter espaco)
gq_t:   lda.b NLIV
        cmp.b R1
        bcc gq_expulsa
        ldy #$0000
-       lda.w SCACHE,y
        beq gq_tem
        tya
        clc
        adc #$0020
        tay
        cpy #$0800
        bne -
gq_expulsa:                     ; a mais antiga que nao esta na tela nem no quadro em montagem
        ldy #$0000
        lda #$0001
        sta.b R2
        lda #$FFFF
        sta.b R3
-       lda.w SCACHE,y
        beq +
        lda.b TQ
        sec
        sbc.w SCACHE+2,y
        cmp.b R2
        beq +
        bcc +
        sta.b R2
        sty.b R3
+       tya
        clc
        adc #$0020
        tay
        cpy #$0800
        bne -
        ldy.b R3
        bmi gq_falha
        jsr solta_entrada
        bra gq_t
gq_falha:
        clc
        rts
gq_tem: ; Y = entrada
        lda.b R6
        sta.w SCACHE,y
        tax
        lda.b TQ
        sta.w SCACHE+2,y
        lda.b R1
        sta.w SCACHE+4,y
        tya
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        inc a
        sep #$20
        sta.w FCACHE,x
        rep #$20
        ; origem na ROM: grupo * 256
        ldx.b REGP
        lda.l SPRREG+6,x
        sta.b R5               ; grupo
        phy
gq_u:   dec.b NLIV
        ldx.b NLIV
        sep #$20
        lda.w LIVRES,x
        sta.w SCACHE+6,y
        rep #$20
        iny
        and #$00FF
        sta.b R2
        and #$0003
        asl a
        asl a
        sta.b R3
        lda.b R2
        and #$00FC
        asl a
        asl a
        asl a
        ora.b R3               ; tile
        asl a
        asl a
        asl a
        asl a
        ora #$4000
        sta.b R2
        lsr a
        lsr a
        lsr a
        lsr a
        and #$01FF
        pha
        tya                    ; UNT + entrada*64 + 2*i (Y ja avancou 1)
        dec a
        asl a
        tax
        pla
        sta.w UNT,x
        lda.b R5
        xba
        and #$FF00
        sta.b R3
        ldx.b QN
        lda.b R2
        sta.w FILA,x
        clc
        adc #$0100
        sta.w FILA+8,x
        lda.b R3
        sta.w FILA+2,x
        ora #$0080
        sta.w FILA+10,x
        lda.b R5
        xba
        and #$00FF
        clc
        adc #BCEL
        sta.w FILA+4,x
        sta.w FILA+12,x
        lda #$0080
        sta.w FILA+6,x
        sta.w FILA+14,x
        txa
        clc
        adc #$0010
        sta.b QN
        inc.b R5
        dec.b R1
        beq fx2380
        jmp gq_u
fx2380:
        ply
        sec
        rts
solta_entrada:                  ; Y = entrada: devolve as unidades
        ldx.w SCACHE,y
        sep #$20
        stz.w FCACHE,x
        rep #$20
        lda #$0000
        sta.w SCACHE,y
        lda.w SCACHE+4,y
        sta.b R2
        ldx.b NLIV
        sep #$20
-       lda.w SCACHE+6,y
        sta.w LIVRES,x
        iny
        inx
        dec.b R2
        bne -
        rep #$20
        stx.b NLIV
        rts

; ================================================================ camada de texto (BG3)
texto:
        ; confere 5 linhas por quadro (todas se a tela esta sendo refeita)
        stz.b R7               ; algo mudou
        lda #5
        ldx.b TUDO
        beq +
        lda #28
        stz.b VLIN
+       sta.b CNT
tx_l:   ldx.b VLIN
        lda.l $7F0000+lin_src,x ; X = linha*2
        sta.b SRC
        lda.l $7F0000+lin_tsh,x
        sta.b DST
        tay
        ldx.b SRC
.REPT 13 INDEX I
        lda.l $420000+0+I*2,x
        cmp.w TSH+0+I*2,y
        bne tx_d0
.ENDR
        bra +
tx_d0:  jmp tx_dif
+
.REPT 14 INDEX I
        lda.l $420000+26+I*2,x
        cmp.w TSH+26+I*2,y
        bne tx_d1
.ENDR
        bra +
tx_d1:  jmp tx_dif
+
.REPT 13 INDEX I
        lda.l $420000+54+I*2,x
        cmp.w TSH+54+I*2,y
        bne tx_d2
.ENDR
        bra +
tx_d2:  jmp tx_dif
+
        jmp tx_prox
tx_dif: jsr le_linha
        inc.b R7
tx_prox:
        lda.b VLIN
        inc a
        inc a
        cmp #56
        bcc +
        lda #0
+       sta.b VLIN
        dec.b CNT
        beq +
        jmp tx_l
+       lda.b R7
        beq +
        jsr faixas
+       ; redesenha linhas marcadas
        ldx #$0000
-       lda.w TSUJ,x
        beq ++
        lda.b QN
        cmp #$07C0
        bcs +
        stz.w TSUJ,x
        phx
        jsr pinta_linha
        plx
++      inx
        inx
        cpx #56
        bne -
+       ; cores do texto
        lda #8                 ; 2 indices por quadro (todos se refeito)
        ldx.b TUDO
        bne +
        lda #2
+       sta.b CNB
        ldx.b TCI              ; X = indice*2
tc_l:   lda.w TPK,x
        beq tc_prox
        dec a
        sta.b R2               ; paleta<<8 | trio
        phx
        txa
        asl a
        asl a
        tay                    ; Y = indice*8
        lda.b R2
        and #$00FF
        asl a
        asl a
        tax
        lda.b R2
        and #$FF00
        lsr a
        lsr a
        lsr a
        lsr a
        sta.b R3               ; paleta*16
        lda #3
        sta.b R4
-       lda.l TRIOS,x
        and #$00FF
        ora.b R3
        phx
        tax
        lda.l $430000,x
        cmp.w TRAW,y
        beq +
        sta.w TRAW,y
        jsr cor
        sta.w CGBUF+2,y
        inc.b CGSUJO
+       plx
        inx
        iny
        iny
        dec.b R4
        bne -
        plx
tc_prox:
        inx
        inx
        cpx #$0010
        bcc +
        ldx #$0000
+       dec.b CNB
        bne tc_l
        stx.b TCI
        rts

; copia a linha VLIN para TSH e mede os limites
le_linha:
        ldx.b SRC
        ldy.b DST
        lda #$FFFF
        sta.b R2               ; min
        sta.b R3               ; max
        stz.b R4               ; centro (bit 0 = col 19, bit 1 = col 20)
        stz.b R1
-       lda.l $420000,x
        sta.w TSH,y
        phx
        and #$01FF
        tax
        lda.l TRIOC,x
        plx
        and #$00FF
        cmp #$00FF
        beq +
        lda.b R1
        sta.b R3
        cmp #19
        bne ++
        inc.b R4
++      cmp #20
        bne ++
        inc.b R4
++      lda.b R2
        bpl +
        lda.b R1
        sta.b R2
+       inx
        inx
        iny
        iny
        inc.b R1
        lda.b R1
        cmp #40
        bne -
        ldx.b VLIN
        lda.b R4
        cmp #2
        bne +
        lda #1
        bra ++
+       lda #0
++      sta.w TCRUZ,x
        beq +
        lda #$FFFF             ; linha que cruza o centro nao conta
        sta.b R2
        sta.b R3
+       lda.b R2
        sta.w TMIN,x
        lda.b R3
        sta.w TMAX,x
        lda #1
        sta.w TSUJ,x
        rts

; deslocamento de cada faixa para caber em 32 colunas
faixas:
        ldy #$0000             ; faixa*2
fx_l:   stz.b R1
        stz.b R2
        ldx #$0000
-       lda.l $7F0000+lin_faixa,x
        sta.b R3
        cpy.b R3
        bne +
        lda.w TMIN,x
        bmi +
        lda #4
        sec
        sbc.w TMIN,x
        bmi ++
        cmp.b R1
        bcc ++
        sta.b R1
++      lda.w TMAX,x
        sec
        sbc #35
        bmi +
        cmp.b R2
        bcc +
        sta.b R2
+       inx
        inx
        cpx #56
        bne -
        lda.b R1
        cmp.w BSL,y
        bne +
        lda.b R2
        cmp.w BSR,y
        beq fx_prox
+       lda.b R1
        sta.w BSL,y
        lda.b R2
        sta.w BSR,y
        ldx #$0000
-       lda.l $7F0000+lin_faixa,x
        sta.b R3
        cpy.b R3
        bne +
        lda #1
        sta.w TSUJ,x
+       inx
        inx
        cpx #56
        bne -
fx_prox:
        iny
        iny
        cpy #$0006
        bne fx_l
        rts

; pinta a linha X/2 no mapa do BG3 e enfileira
pinta_linha:
        stx.b R7
        txa
        asl a
        asl a
        asl a
        asl a
        asl a
        clc
        adc #TMAPA
        sta.b DST
        tay
        ldx #32
        lda #$2000
-       sta.w $0000,y
        iny
        iny
        dex
        bne -
        ldx.b R7
        lda.l $7F0000+lin_faixa,x
        tay
        stz.b R5
        stz.b R6
        lda.w TCRUZ,x
        bne +
        lda.w BSL,y
        sta.b R5
        lda.w BSR,y
        sta.b R6
+       lda.b R5
        sec
        sbc #4
        asl a
        clc
        adc.b DST
        sta.b R5               ; destino da coluna 0 (metade esquerda)
        lda.l $7F0000+lin_tsh,x
        tax
        lda #20
        sta.b CNP
        jsr pinta_metade
        lda #16
        sec
        sbc.b R6
        asl a
        clc
        adc.b DST
        sta.b R5
        lda #20
        sta.b CNP
        jsr pinta_metade
        lda.b DST
        sta.b R3
        sec
        sbc #TMAPA
        lsr a
        clc
        adc #$3C00
        sta.b R2
        lda #$0040
        sta.b R4
        jmp enfileira7E
pinta_metade:
-       lda.w TSH,x
        and #$01FF
        phx
        tax
        lda.l TRIOC,x
        plx
        and #$00FF
        cmp #$00FF
        beq pm_prox
        sta.b R1
        lda.b R5
        cmp.b DST
        bcc pm_prox
        sec
        sbc.b DST
        cmp #64
        bcs pm_prox
        lda.w TSH,x
        and #$0E00
        lsr a
        ora.b R1
        inc a
        jsr pal_texto          ; A = indice << 10
        ora #$2000
        sta.b R1
        lda.w TSH,x
        and #$01FF
        ora.b R1
        ldy.b R5
        sta.w $0000,y
pm_prox:
        inx
        inx
        inc.b R5
        inc.b R5
        dec.b CNP
        bne -
        rts
; chave A -> indice de paleta do BG3 << 10
pal_texto:
        ldy #$0000
-       cmp.w TPK,y
        beq +
        iny
        iny
        cpy #$0010
        bne -
        ldy #$0000
        pha
-       lda.w TPK,y
        beq pt_livre
        iny
        iny
        cpy #$0010
        bne -
        ; cheio: recomeca a distribuicao (no maximo a cada 16 quadros)
        lda.b TQ
        sec
        sbc.b REDTXT
        cmp #16
        bcc pt_forca
        lda.b TQ
        sta.b REDTXT
        ldy #$000E
        lda #$0000
-       sta.w TPK,y
        dey
        dey
        bpl -
        phx
        ldx #54
        lda #1
-       sta.w TSUJ,x
        dex
        dex
        bpl -
        plx
        ldy #$0000
        bra pt_livre
pt_forca:
        ldy #$000E
pt_livre:
        pla
        sta.w TPK,y
+       tya
        xba
        asl a
        rts

lin_src:
.REPT 28 INDEX I
        .DW I*128+48
.ENDR
lin_tsh:
.REPT 28 INDEX I
        .DW I*80
.ENDR
lin_faixa:
        .DW 0,0,0,0
.REPT 19
        .DW 2
.ENDR
        .DW 4,4,4,4,4

; ================================================================ envio (NMI ou tela apagada)
descarrega:                     ; fila inteira, com a tela apagada
        phb
        pea $0000
        plb
        plb
        ldx.b QI
-       cpx.b QN
        bcs +
        jsr um_dma
        bra -
+       stz.b QI
        stz.b QN
        plb
        rts
um_dma: lda.w FILA+6,x
        sta.b N1
        bpl +
        lda #$0081
        bra ++
+       lda #$0080
++      sep #$20
        sta $2115
        lda #$01
        sta $4300
        lda #$18
        sta $4301
        lda.w FILA+4,x
        sta $4304
        rep #$20
        lda.w FILA,x
        sta $2116
        lda.w FILA+2,x
        sta $4302
        lda.b N1
        and #$7FFF
        sta $4305
        sep #$20
        lda #1
        sta $420B
        rep #$20
        txa
        clc
        adc #$0008
        tax
        rts

nmi2:   rep #$30
        pha
        phx
        phy
        phb
        phd
        lda #$0000
        tcd
        sep #$20
        pha
        plb
        lda $4210
        rep #$20
        inc.b TIQUE
        lda.b TIQUE
        sta C_TIQUE
        lda.b PRONTO
        beq nm_ctl
        jsr despacha
        lda.b PRONTO
        beq nm_ctl
        lda.b BRANCO
        bne nm_ctl
        lda #4                 ; a carga continua no proximo VBlank: o jogo segue sem esperar
        sta C_DES
nm_ctl: ; controles: SNES BYsS udlr AXLR -> arcade (ativo em 0)
        sep #$20
-       lda $4212
        lsr a
        bcs -
        rep #$20
        lda $4218
        jsr traduz_ctl
        sta.b N3
        lda $421A
        jsr traduz_ctl
        xba
        ora.b N3
        eor #$FFFF
        xba                    ; P1 no byte alto
        sta C_P1P2
        ; fichas e start: SVC bits 0/1 = ficha 1/2, 4/5 = start 1/2
        stz.b N3
        lda $4218
        bit #$2000
        beq +
        inc.b N3
+       bit #$1000
        beq +
        lda.b N3
        ora #$0010
        sta.b N3
+       lda $421A
        bit #$2000
        beq +
        lda.b N3
        ora #$0002
        sta.b N3
+       bit #$1000
        beq +
        lda.b N3
        ora #$0020
        sta.b N3
+       lda.b N3
        eor #$00FF
        xba
        sta C_SVC
        rep #$30
        pld
        plb
        ply
        plx
        pla
        rti
traduz_ctl:                     ; -> 7 esq 6 dir 5 cima 4 baixo 2 magia 1 ataque 0 pulo
        sta.b N4
        lda #$0000
        ldx #$0000
-       asl.b N4
        bcc +
        ora.l $7F0000+tab_ctl,x
+       inx
        inx
        cpx #24
        bne -
        rts
tab_ctl: .DW $01, $02, $00, $00, $20, $10, $80, $40, $04, $04, $00, $00

despacha:
        ldy #ORCAM
        ldx.b QI
-       cpx.b QN
        bcs ds_final
        lda.w FILA+6,x
        and #$7FFF
        clc
        adc #130
        sta.b N2
        tya
        sec
        sbc.b N2
        bcc ds_mais
        tay
        jsr um_dma
        bra -
ds_mais:
        stx.b QI
        rts
ds_final:
        stx.b QI
        cpy #1100
        bcs +
        cpy #ORCAM             ; vblank inteiro
        beq +
        rts
+       ldx #$0000
        stx $2102
        ldx #$0400
        stx $4300
        ldx #OAMB
        stx $4302
        ldx #544
        stx $4305
        sep #$20
        stz $4304
        lda #1
        sta $420B
        rep #$20
        lda.b CGSUJO
        beq +
        stz.b CGSUJO
        ldx #$2200
        stx $4300
        ldx #CGBUF
        stx $4302
        ldx #512
        stx $4305
        sep #$20
        stz $2121
        lda #1
        sta $420B
        rep #$20
+       sep #$20
        lda.b POSX
        sta $210D
        lda.b POSX+1
        sta $210D
        rep #$20
        lda.b POSY
        dec a
        sep #$20
        sta $210E
        xba
        sta $210E
        lda.b POSX+2
        sta $210F
        lda.b POSX+3
        sta $210F
        rep #$20
        lda.b POSY+2
        dec a
        sep #$20
        sta $2110
        xba
        sta $2110
        lda #$FF
        sta $2112
        sta $2112
        lda #$0F
        sta $2100
        rep #$20
        stz.b PRONTO
        rts
.INCLUDE "som.asm"
.ENDS
