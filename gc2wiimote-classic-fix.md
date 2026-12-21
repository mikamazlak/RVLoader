# Correção do Classic Controller no GC2Wiimote (RVLoader v2.1) — patch binário

## Resultado
`bt-classic-fix.bin` — bt.bin da v2.1 com o modo Classic Controller
implementado por patch binário. Validado por emulação (Unicorn, Thumb
big-endian) executando o construtor de relatório real do módulo com a cave
nova. A correção de Plus/HOME (Build B) foi confirmada em Brawl
no Wii físico. O arquivo cresce 512 bytes
(23980 → 24492) porque não havia code cave livre no segmento de texto;
todos os endereços virtuais originais são preservados.

- Original: SHA-256 `1e8c732777859d35a6793c565befc0f10830ea22da989eb345dfd08e5b9fb8e7`
- Build A (zip original): SHA-256 `f285926cf36f427067e011f214a23ac84abb7fe3002ffe60f0863b720e8b11d4`
- Build B (saída atual do script): SHA-256 `fe4b52dec69a940c349184ca3e7303bc765e0fe39f95d8fe4ffd85ab76b89490`
- Script reproduzível: `gc2wiimote-classic-fix.py` (confere o SHA do
  original antes de aplicar; modo `--id-only` gera variante de mesmo
  tamanho só com o ID corrigido, que NÃO faz os botões funcionarem).

## Os três patches
O bt.bin é um ELF ARM big-endian; texto em VA `0x138b0000`
(file offset = VA − 0x138b0000 + 0x108), dados em VA `0x138b5000`.

1. **ID da extensão** — literal em VA `0x138b2010` (file `0x2118`):
   `a4201010` → `a4200101`. O `SetExtension` (VA `0x138b1fc4`) passa a
   gravar o ID Classic válido `00 00 A4 20 01 01` em `0x138b845a`
   (antes: `00 00 A4 20 10 10`, que nenhum jogo reconhece).
2. **Hook** — VA `0x138b219c` (file `0x21a4`), no construtor do relatório
   da extensão (`0x138b2180`): `2901 d1fb` (`cmp r1,#1; bne exit`) →
   `f001 fa34` (`bl 0x138b3608`). A cave despacha: ext=1 volta para o
   caminho Nunchuk original (`0x138b21a0`), ext=2 gera o relatório
   Classic, outros valores saem sem escrever (como antes).
3. **Code cave** — 328 bytes de Thumb-1 (ARMv5, sem Thumb-2) em
   VA `0x138b3608`, inserida no fim do segmento de texto, expandido em
   `0x200` bytes: phdr[3] filesz/memsz `0x3608→0x3808`, phdr[4] (dados)
   offset `0x3710→0x3910`. Conteúdo dos dados e do texto original
   preservado byte a byte fora os patches 1 e 2.

## O que a cave faz
- Para os 15 campos de botão CC do mapa (`config+0x74..0xac`, com
  modifiers em `+0x10c..` e negModifiers em `+0x1a4..`), chama o
  `checkPressed` original (`0x138b1eea`) e limpa o bit correspondente
  (botões Classic são ativos em 0) numa palavra inicializada em `0xffff`.
  Tabela de máscaras no fim da cave, na ordem DU DD DR DL A B X Y RA LA
  RD LD Plus Minus Home. O Build B corrige os valores trocados no
  Build A: Plus = `0x0400`, Home = `0x0800`.
- `CC R/L analog` pressionado ⇒ RT/LT = 31 (fundo de curso);
  `CC R/L digital` aciona BRT/BLT **e** BZR/BZL (o mapa não tem campos
  ZL/ZR separados).
- Sticks via helper original (`0x138b1f74`) com os campos
  `CC L Stick`/`CC R Stick`, escalados LX/LY 8→6 bits e RX/RY 8→5 bits.
- Empacota os 6 bytes no formato 0x01 do Classic (WiiBrew) em
  `0x138b8360`, o mesmo buffer que o caminho Nunchuk usa — ou seja,
  mesmo caminho de leitura/criptografia que já funciona hoje.

## Validação em emulação
Executando o construtor real (`0x138b2180`) no Unicorn:
- Classic com A+DU+R-analog+L-digital e sticks nos extremos:
  `ff c0 9f 1f dd 6e` (esperado, calculado à mão do formato WiiBrew).
- Classic parado, sticks no centro: `a0 20 10 00 ff ff` (esperado).
- Cada um dos 15 campos isolado limpa exatamente o bit certo;
  RA ⇒ RT=31, LA ⇒ LT=31.
- Regressão: Nunchuk continua gerando relatório (`ff 00 80 80 b3 00`
  no cenário de teste), ext=0 zera os 6 bytes.
- `SetExtension(2)` grava ID `0000a4200101`; `SetExtension(1)` mantém
  `0000a4200000`.

## Validação em Wii físico
- **Super Smash Bros. Brawl:** no Build A, Start abriu o menu HOME e
  Z+Start enviou Plus. Com o mesmo mapa no Build B, Start pausou o jogo
  como Classic Plus e Z+Start abriu o menu HOME. A entrada dupla
  (GameCube nativo e Classic virtual) persistiu com PADRead em Redirect.
- **Xenoblade Chronicles:** funcionou sem problemas no Build B.
- **Monster Hunter Tri:** o controle foi reconhecido e respondeu no
  Build B; nem todos os botões e analógicos foram conferidos.
- **The Last Story:** a mensagem de perda de comunicação com o Wii Remote
  apareceu com PADRead Auto e Bypass, e também com o módulo oficial v2.1
  em modo Nunchuk; não é regressão deste patch.
- **Cursor do menu HOME:** com o Classic virtual, o cursor volta ao
  centro da tela ao soltar o analógico. Com um Classic real, o cursor fica
  parado enquanto não há ponteiro do Wii Remote ativo; o ponteiro do Wii
  Remote virtual parece assumir o controle ao soltar. Sem impacto visto
  em jogo.

O `bt.bin` dentro de `RVLoader_v2.1-CC-Fixed.zip` agora é o Build B.

## Limitações honestas
- Só formato de dados 0x01 (6 bytes). Jogos que pedem formato 0x02/0x03
  (Classic Pro) não são tratados — a maioria usa 0x01.
- Calibração da extensão (registros `0x20..`) continua a genérica que o
  módulo já grava; sticks podem ficar levemente fora do centro em jogos
  que usam calibração.
- Triggers analógicos são tudo-ou-nada (0 ou 31), sem meio curso.
- Jogador 2, tilt e MotionPlus continuam como na v2.1 (não suportados).

## Instalação e teste
1. No USB, faça backup de `rvloader/Hiidra/modules/bt.bin`
   (ex.: renomeie para `bt.bin.orig`).
2. Copie `bt-classic-fix.bin` para `rvloader/Hiidra/modules/bt.bin`.
3. No RVLoader, escolha um jogo com suporte a Classic, mas sem suporte
   nativo ao controle de GameCube (ex.: Xenoblade Chronicles), para
   testar apenas o Classic virtual. B → Bluetooth = No, GC2Wiimote = Yes → Configure:
   extensão Classic, mapeamento completo, salvar com Start.
4. Abra o jogo e teste D-pad, A/B/X/Y, sticks e L/R.

## Como reverter
Apague o `bt.bin` patcheado e renomeie `bt.bin.orig` de volta para
`bt.bin`. Nada é gravado na NAND por este patch; é só o arquivo no USB.
