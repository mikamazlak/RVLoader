# GC2Wiimote Classic não funciona no RVLoader v2.1 — causa encontrada

## Veredito
**Bug/não-implementação no `bt.bin` fechado da v2.1.** Não é configuração nem
formato do mapa. O frontend (Lua + C++) grava `extension=2` e os campos CC
corretamente, mas o módulo emulador nunca gera dados de Classic Controller e
ainda grava o ID da extensão errado. Sem correção lançada (última release
v2.1, 2024-07-26; issue #124 aberta sem resposta). Gerar o `map.conf`
manualmente **não resolve** — o arquivo do Hyuk já está certo.

## Evidências (desmontagem Thumb BE do bt.bin, SHA-256 1e8c7327…)
1. **Leitura do mapa OK**: função em `0x138b17dc` confere magic `0x574D4549`,
   versão `0x0100`, lê 488 bytes para a config global `0x138b805c`.
   `extension` fica em config+0x10.
2. **SetExtension** (`0x138b1fc4`): ext=0 zera ID; ext=1 chama `0x138b16b0`,
   que grava ID Nunchuk correto `00 00 A4 20 00 00` em `0x138b845a`;
   ext=2 grava `0xA4201010` em `0x138b845c` e depois sobrescreve o 1º byte
   com `01`, resultando ID `00 00 01 20 10 10` — o correto do Classic é
   `00 00 A4 20 01 01`. Jogo nenhum reconhece essa extensão.
3. **Dados CC nunca gerados**: o construtor de relatório da extensão
   (`0x138b2180`, chamado de `0x138b2266` e `0x138b2854`) só trata ext=0
   (zera 6 bytes) e ext=1 (Nunchuk: stick/C/Z lidos dos offsets
   0x5C/0x60/0x64 do mapping). Para ext=2 retorna sem escrever nada.
4. **Campos CC nunca lidos**: varredura de todas as leituras com base na
   config mostra uso só dos campos WM (0x20–0x58) e NU (0x5C–0x6C);
   nenhum acesso aos campos CC do mapping (0x74–0xB4), modifiers ou
   negModifiers. O mapeamento Classic é ignorado por completo.
5. Frontend inocente: `gc2wiimote.lua` da v2.1 é idêntico ao da main atual;
   `EXT_CLASSIC=2` (`gc2wiimote.h`), gravação é `fwrite` da struct inteira
   de 488 bytes (`guigamesview.cpp:1134`). Campo `size` vai 0 (nunca
   preenchido) mas o bt.bin o ignora — não é a causa.
6. Corroboração externa: issue #124 (2026-07-26) relata exatamente "CC
   mapping, none of the buttons work", aberta e sem resposta; relato no
   BitBuilt de VC travado em "You will need the Classic Controller" mesmo
   configurando Classic.

## Formato do wmemu/<ID>_map.conf (488 bytes, u32 big-endian)
| Offset | Campo |
|---|---|
| 0x00 | magic 0x574D4549 |
| 0x04 | version 0x0100 |
| 0x08 | size (0; ignorado) |
| 0x0C | orientation 0=Standard 1=Sideways |
| 0x10 | extension 0=None 1=Nunchuk 2=Classic |
| 0x14 | mpEnabled |
| 0x18 | IRMode |
| 0x1C | IRTimeout |
| 0x20 | mapping[38] (WM×15, NU×6, CC×17) |
| 0xB8 | modifiers[38] |
| 0x150 | negModifiers[38] |

Bits GC: DL=1 DR=2 DD=4 DU=8 Z=16 R=32 L=64 A=256 B=512 X=1024 Y=2048
Start=4096 Stick=65536 C-Stick=131072 (direções de stick nos bits 20–27).

Ferramenta: `gc2wiimote-map-tool.py` (gera/inspeciona; útil p/ Wiimote e
Nunchuk e para conferir o arquivo do Hyuk — não conserta o Classic).

## Solução prática
- Classic via GC2Wiimote na v2.1: **impossível** sem bt.bin corrigido
  (fechado, sem fonte, sem release nova). Patch binário só do ID não basta,
  pois os dados CC também não são gerados.
- Usar modo **Wiimote+Nunchuk** (funciona) mapeando os botões do jogo nele.
- Para Classic de verdade: Wiimote+Classic reais, adaptador GC Extenmote
  (exige Wiimote real) ou patches Classic por jogo via outro loader.
- Vale comentar na issue #124 com esta evidência técnica para pressionar a
  correção.
