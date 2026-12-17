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
