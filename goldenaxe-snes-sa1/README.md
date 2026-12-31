# Golden Axe (fliperama) para Super Nintendo com SA-1

Ferramentas que convertem o Golden Axe de fliperama (Sega System 16B, versão `goldnaxe`) em uma ROM de SNES com o chip SA-1.
O programa original é traduzido do 68000 para o 65816, instrução por instrução: não é um jogo refeito.

**Este repositório não contém o jogo.** Para gerar a ROM você precisa da sua própria cópia de `goldnaxe.zip`.

- **Velocidade:** a lógica roda a 60 quadros por segundo e a imagem fica em média entre 58,5 e 59,8, com quedas curtas em cenas
  de magias grandes e chefes.
- **Emuladores:** a versão atual foi medida no bsnes e no snes9x; uma versão anterior também rodou no Mesen.
- **Console:** exige um cartucho com suporte a SA-1. Ainda não foi testado em um SNES real.
- **Som:** a ROM gerada só com este repositório sai **sem som**, porque os sons convertidos são material do jogo.

## Como compilar (Linux)

1. Instale os módulos: `pip install numpy capstone pillow`
2. Ponha a sua ROM em `game/goldnaxe.zip` (conjunto `goldnaxe` do MAME, com o i8751 317-0123A).
3. Baixe o [PVSnesLib](https://github.com/alekmaul/pvsneslib) e copie `wla-65816`, `wla-spc700` e `wlalink` para
   `lib/devkitsnes/bin/`. Foi usado o WLA DX 10.7a.
4. Rode `port_snes/compila.sh`. A ROM sai em `port_snes/saida/goldnaxe.sfc`.

Controles, funcionamento interno, testes e diferenças em relação ao fliperama estão em
[`port_snes/LEIA-ME.md`](port_snes/LEIA-ME.md).

## Licença e direitos

O código deste repositório está sob a licença [MIT](LICENSE). Ela não cobre o jogo: Golden Axe, seus gráficos, sons e programa
pertencem à Sega. Projeto de fã, sem fins lucrativos e sem ligação com a Sega ou a Nintendo. Não distribua a ROM gerada.
