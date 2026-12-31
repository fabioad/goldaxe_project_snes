# Golden Axe para Super Nintendo

`saida/goldnaxe.sfc` é o Golden Axe de fliperama (System 16B, versão `goldnaxe`) convertido para cartucho de SNES
com SA-1. O programa é o original: cada instrução do 68000 foi traduzida para 65816. Não é uma demonstração nem o
jogo refeito.

    ./compila.sh          gera saida/goldnaxe.sfc a partir de ../game/goldnaxe.zip (menos de 1 minuto)
    ./compila.sh jogar    compila e abre no emulador (EMU=nome escolhe qual)

A preparação está no [README](../README.md). Precisa de Python 3 com `numpy`, `capstone` e `pillow`. Os montadores são os da pasta `../lib` (`wla-65816`, `wla-spc700`, `wlalink`).

| SNES | Fliperama |
|---|---|
| Select | ficha |
| Start | start |
| Y | ataque |
| B | pulo |
| A ou X | magia |

O segundo jogador usa o segundo controle, com a própria ficha.

## Como a conversão funciona

| Fliperama | SNES | Onde está |
|---|---|---|
| 68000 a 10 MHz | SA-1 a 10,7 MHz, código traduzido instrução por instrução | `ferramentas/analise.py`, `tradutor.py`, `asm816.py` |
| Rotinas de apoio (multiplicação, divisão, desvios) | escritas à mão | `fonte/sa1.asm` |
| Microcontrolador i8751 | refeito em 65816 | `fonte/sa1.asm`, `rt_quadro` |
| Chips de tiles e sprites | CPU do SNES converte para BG1, BG2, BG3 e OBJ a cada quadro | `fonte/snes.asm` |
| YM2151 (música e efeitos) e uPD7759 (vozes) | SPC700 com amostras | `fonte/som_spc.asm`, `fonte/som.asm`, `ferramentas/som/` |

**Programa.** O tradutor percorre o código a partir dos vetores e das rotinas vistas em execução no MAME
(`dados/entradas.json`), descobre quais flags e metades de registradores são usados depois e emite só o necessário.
D0-D7 e A0-A7 ficam na página direta, de `$00` a `$3F`. Em `ferramentas/ganchos.py` estão os poucos trechos trocados por
código próprio. Para ler o resultado, com o 68000 ao lado do 65816:

    python3 ferramentas/listagem.py saida/traduzido.asm

**Vídeo.** O System 16B tem 128 paletas de tiles; o SNES, 8. O programa monta as paletas em tempo real, juntando dois
grupos de 8 cores em cada uma, e aproxima as cores quando falta espaço.

**Som.** As notas vieram dos registros do YM2151 gravados no MAME. Cada timbre virou uma amostra BRR, gerada com o chip
emulado. Vozes e magias longas não cabem nos 64 KB do SPC700 e são enviadas durante a reprodução.
O resultado fica em `dados/som.bin.gz`, que não acompanha o repositório porque contém sons do jogo. Sem ele, a ROM sai muda.
Os scripts da conversão estão em `ferramentas/som/`, mas dependem de gravações feitas no MAME (efeitos, vozes e registros do
YM2151) e do módulo Python `ymfm`.

## O que foi verificado

- **Programa:** `ferramentas/verifica.c` executa o 68000 (Unicorn) e o 65816 lado a lado e compara registradores e memória a
  cada bloco. Em 225.000 quadros (cerca de 1 hora de jogo), nas várias fases, 0 diferenças. Os trechos de `ganchos.py` que
  mudam a ordem das operações são comparados no fim, não a cada bloco.
- **Emuladores:** snes9x, bsnes e Mesen.
- **Som:** os 53 efeitos e vozes foram comparados com as gravações do MAME (duração, volume e espectro), e as 13 músicas,
  com o YM2151 emulado.
- **Dois jogadores:** ficha, entrada no meio da fase e combate.
- **Sprites:** em 10.000 quadros das 5 fases, a lista enviada ao SNES foi comparada com um cálculo independente da posição de cada
  bloco (cerca de 356.000): 0 diferenças.

Não foi testado em um SNES real.

## Diferenças em relação ao fliperama

- **Largura:** o SNES mostra 256 pontos e o fliperama, 320. A imagem acompanha o jogador. O aviso do
  FBI, o título, a biografia do AX-BATTLER e o mapa do final foram refeitos para caber (`ferramentas/telas.py`). A escolha
  de personagem, o mapa entre as fases e o ranking com dois jogadores ainda aparecem cortados dos lados.
- **Quadros pulados:** a imagem é redesenhada quase sempre a 60 quadros por segundo. Em partidas de 20.000 quadros, uma em
  cada fase inicial (0 a 4), a média foi de 58,5 a 59,7 por segundo no bsnes e de 59,0 a 59,8 no snes9x. O que falta fica em
  poucas cenas, com magias grandes ou chefes: nelas o desenho pode cair por instantes para 30 a 50 por segundo.
- **Animação atrasada:** quando entram muitas figuras novas ao mesmo tempo, um personagem pode mostrar a pose anterior por até 3
  quadros (0,05 s), em vez de a tela inteira perder um quadro. O jogo em si não atrasa.
- **Cores:** o retrato do jogador 2 fica avermelhado (a camada de texto só tem 8 paletas de 3 cores). Há pequenas
  diferenças de cor na água de uma fase e durante alguns clarões.
- **Sprites com zoom** aparecem no tamanho normal.
- **Timbre:** as músicas têm as mesmas notas, mas são amostras, sem o vibrato fino do YM2151.
  Efeitos ocupam até 3 das 8 vozes e calam por instantes os canais menos importantes da música.

## Exercícios sugeridos

1. Troque os botões na tabela `tab_ctl`, no fim de `fonte/snes.asm`, e recompile.
2. Gere `saida/traduzido.asm` com `ferramentas/listagem.py` e procure `; 0306A`. É a cópia da lista de sprites; no
   fliperama ela percorre 384 posições por quadro, quase todas vazias. Por que valeu a pena reescrevê-la?
3. O 65816 guarda o byte baixo primeiro e o 68000, o alto. Descubra como `tradutor.py` acessa um byte isolado da memória.

A ROM contém o jogo da Sega: use só em aula e não distribua.
