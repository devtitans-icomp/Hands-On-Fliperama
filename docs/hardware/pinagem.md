# Pinagem e rastreabilidade

Rastreabilidade completa da entrada do Fliperama, do botão físico até a ação no emulador:

**Função física → Pino do header → GPIO BCM → Scancode Linux → Android KeyCode → Ação no emulador**

Placa: Raspberry Pi 4 Model B (header de 40 pinos). Todos os botões são **normalmente abertos**, ligados entre o GPIO e o **GND comum**.

Esquemáticos de origem: `img/esquematico-player1.png` e `img/esquematico-player2.png`.

## Player 1

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação no emulador |
|---|---|---|---|---|---|
| S1 UP | 7 | GPIO4 | A confirmar (`.dts`) | A confirmar (`.kl`) | A confirmar |
| S2 DOWN | 29 | GPIO5 | A confirmar | A confirmar | A confirmar |
| S3 LEFT | 31 | GPIO6 | A confirmar | A confirmar | A confirmar |
| S4 RIGHT | 32 | GPIO12 | A confirmar | A confirmar | A confirmar |
| S5 A | 33 | GPIO13 | A confirmar | A confirmar | A confirmar |
| S6 B | 36 | GPIO16 | A confirmar | A confirmar | A confirmar |
| S7 C | 11 | GPIO17 | A confirmar | A confirmar | A confirmar |
| S8 D | 12 | GPIO18 | A confirmar | A confirmar | A confirmar |
| S9 START | A confirmar (19 ou 35) | A confirmar (GPIO10 ou GPIO19) | A confirmar | A confirmar | A confirmar |

## Player 2

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação no emulador |
|---|---|---|---|---|---|
| S1 UP | 38 | GPIO20 | A confirmar | A confirmar | A confirmar |
| S2 DOWN | 40 | GPIO21 | A confirmar | A confirmar | A confirmar |
| S3 LEFT | 15 | GPIO22 | A confirmar | A confirmar | A confirmar |
| S4 RIGHT | 16 | GPIO23 | A confirmar | A confirmar | A confirmar |
| S5 A | 18 | GPIO24 | A confirmar | A confirmar | A confirmar |
| S6 B | 22 | GPIO25 | A confirmar | A confirmar | A confirmar |
| S7 C | 37 | GPIO26 | A confirmar | A confirmar | A confirmar |
| S8 D | 13 | GPIO27 | A confirmar | A confirmar | A confirmar |
| S9 START | 8 | GPIO14 | A confirmar | A confirmar | A confirmar |

## Botões de serviço e desligamento

| Função física | Pino header | GPIO BCM | Scancode Linux | Android KeyCode | Ação |
|---|---|---|---|---|---|
| Botão(ões) de serviço | A definir | A definir | A definir | A definir | A definir |
| Shutdown (`gpio-shutdown`) | A definir | A definir | `KEY_POWER` | `POWER` | Desligamento limpo |

## Malha de GND

Os dois jogadores compartilham o terra comum, ligado aos pinos **30** e **34** do header em cada esquemático. Todos os botões fecham o contato entre o seu GPIO e esse GND.

## Observações de hardware

- **GPIO14 (pino 8)** é o TX da UART0. Usá-lo como botão (P2 START) impede o uso de console serial neste pino para depurar o AOSP.
- **GPIO10 (pino 19)** é o MOSI do SPI0. Só pode servir de botão se o SPI estiver desabilitado.
- **GPIO12 e GPIO13** (PWM0/PWM1) e **GPIO18 e GPIO19**: só são seguros como botões se o áudio sair pela HDMI.
