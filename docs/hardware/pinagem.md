# Pinagem e rastreabilidade

Rastreabilidade da entrada do Fliperama, do botão físico até o Android KeyCode:

**Função física → Pino do header → GPIO BCM → Scancode Linux → Android KeyCode → Ação no emulador**

Placa: Raspberry Pi 4 Model B (header de 40 pinos). Todos os botões são **normalmente abertos**, ligados entre o GPIO e o **GND comum**, com pull-up interno habilitado pelo overlay.

Esquemáticos: [`img/esquematico-player1.png`](img/esquematico-player1.png) e [`img/esquematico-player2.png`](img/esquematico-player2.png).

> **Status:** as colunas de pino e GPIO vêm dos esquemáticos. Scancode e KeyCode seguem o overlay proposto em [`device-tree.md`](device-tree.md) e o `Generic.kl` padrão do AOSP, e **ainda não foram validados em hardware**. A coluna de ação no emulador depende do mapeamento do emulador, ainda não definido.

## Player 1

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação no emulador |
|---|---|---|---|---|---|
| S1 UP | 7 | GPIO4 | `KEY_UP` (103) | `DPAD_UP` (19) | A definir |
| S2 DOWN | 29 | GPIO5 | `KEY_DOWN` (108) | `DPAD_DOWN` (20) | A definir |
| S3 LEFT | 31 | GPIO6 | `KEY_LEFT` (105) | `DPAD_LEFT` (21) | A definir |
| S4 RIGHT | 32 | GPIO12 | `KEY_RIGHT` (106) | `DPAD_RIGHT` (22) | A definir |
| S5 A | 33 | GPIO13 | `BTN_SOUTH` (304) | `BUTTON_A` (96) | A definir |
| S6 B | 36 | GPIO16 | `BTN_EAST` (305) | `BUTTON_B` (97) | A definir |
| S7 C | 11 | GPIO17 | `BTN_NORTH` (307) | `BUTTON_X` (99) | A definir |
| S8 D | 12 | GPIO18 | `BTN_WEST` (308) | `BUTTON_Y` (100) | A definir |
| S9 START | 35 | GPIO19 | `BTN_START` (315) | `BUTTON_START` (108) | A definir |

## Player 2

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação no emulador |
|---|---|---|---|---|---|
| S1 UP | 38 | GPIO20 | `KEY_UP` (103) | `DPAD_UP` (19) | A definir |
| S2 DOWN | 40 | GPIO21 | `KEY_DOWN` (108) | `DPAD_DOWN` (20) | A definir |
| S3 LEFT | 15 | GPIO22 | `KEY_LEFT` (105) | `DPAD_LEFT` (21) | A definir |
| S4 RIGHT | 16 | GPIO23 | `KEY_RIGHT` (106) | `DPAD_RIGHT` (22) | A definir |
| S5 A | 18 | GPIO24 | `BTN_SOUTH` (304) | `BUTTON_A` (96) | A definir |
| S6 B | 22 | GPIO25 | `BTN_EAST` (305) | `BUTTON_B` (97) | A definir |
| S7 C | 37 | GPIO26 | `BTN_NORTH` (307) | `BUTTON_X` (99) | A definir |
| S8 D | 13 | GPIO27 | `BTN_WEST` (308) | `BUTTON_Y` (100) | A definir |
| S9 START | 8 | GPIO14 | `BTN_START` (315) | `BUTTON_START` (108) | A definir |

Os dois jogadores usam dispositivos de entrada separados (`fliperama-p1` e `fliperama-p2`), por isso os mesmos scancodes se repetem sem conflito.

## Botões de serviço e desligamento

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação |
|---|---|---|---|---|---|
| Botão(ões) de serviço | A definir | A definir | A definir | A definir | A definir |
| Shutdown (`gpio-shutdown`) | A definir | A definir | `KEY_POWER` (116) | `POWER` (26) | Desligamento seguro |

## Malha de GND

Os dois jogadores compartilham o terra comum, ligado aos pinos **30** e **34** do header em cada esquemático. Todo botão fecha o contato entre o seu GPIO e esse GND.

## Observações de hardware

- **GPIO14 (pino 8)** é o TX da UART. O `config.txt` do produto tem `enable_uart=1`, então usá-lo como P2 START conflita com o console serial. Decisão pendente: mover o botão para um pino livre ou desabilitar a UART.
- **GPIO18 e GPIO19 (e 20, 21)** são pinos de I2S/PCM. Só importam se um DAC ou HAT I2S for usado; o `config.txt` mantém `i2s` desabilitado.
- **GPIO3 (pino 5)** está livre nos dois esquemáticos e é o pino padrão do overlay `gpio-shutdown`, ao lado do GND do pino 6.
