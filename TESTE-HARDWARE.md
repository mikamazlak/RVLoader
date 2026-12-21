# Teste em hardware real — 2026-12-17

- **Aparelho:** Wii comum (hardware original, já com RVLoader v2.1 instalado)
- **Patch:** `bt-classic-fix.bin` (24.492 bytes, SHA-256
  `f285926cf36f427067e011f214a23ac84abb7fe3002ffe60f0863b720e8b11d4`),
  gerado pelo script `gc2wiimote-classic-fix.py` a partir do `bt.bin`
  original da v2.1, substituindo `rvloader/Hiidra/modules/bt.bin` no USB
  (com backup do original).
- **Resultado:** o modo Classic Controller do GC2Wiimote funcionou no
  hardware real. O jogo COD, que antes não reconhecia a extensão Classic
  em nenhum teste, respondeu ao controle de GameCube mapeado como Classic
  Controller.
- **Antes do patch:** Wiimote e Wiimote+Nunchuk funcionavam normalmente;
  só o Classic não era reconhecido em jogo nenhum, mesmo com o mapeamento
  completo salvo com Start e Bluetooth = No.

Confirmação do Hyuk na conversa em 2026-12-17: "O COD TA FUNCIONANDO 😭"

# Reteste em hardware real — 2026-12-20

- **Patch:** Build B (Plus/HOME corrigidos), SHA-256
  `fe4b52dec69a940c349184ca3e7303bc765e0fe39f95d8fe4ffd85ab76b89490`,
  comparado com o build acima (Build A). Bluetooth = No, GC2Wiimote = Yes,
  extensão Classic.
- **Super Smash Bros. Brawl:** no Build A, Start (mapeado para Plus) abria
  o menu HOME e Z+Start (mapeado para HOME) agia como Plus. No Build B,
  Start pausou o jogo e Z+Start abriu o menu HOME. O mesmo controle aparece
  duas vezes (GameCube nativo e Classic virtual), mesmo com PADRead
  Redirect.
- **Xenoblade Chronicles:** funcionou sem problemas.
- **Monster Hunter Tri:** reconhecido e respondendo; teste incompleto.
- **The Last Story:** não conecta (Auto e Bypass); falha igual no módulo
  oficial v2.1, então não é regressão.
- **Menu HOME:** o cursor volta ao centro ao soltar o analógico; com um
  Classic real ele fica parado.
