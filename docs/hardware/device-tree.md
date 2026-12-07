# Device Tree Overlay

# Device Tree Overlay (entrada do Fliperama)

Este documento explica como os botões ligados ao header da Raspberry Pi 4B chegam ao Android como teclas.

> **Status:** o overlay [`hardware/dts/fliperama-keys.dts`](../../hardware/dts/fliperama-keys.dts) é uma **proposta ainda não validada em hardware**. Antes de marcar este documento como definitivo, é preciso conferir no equipamento, com os comandos de [`diagnostico.md`](diagnostico.md), que os dois dispositivos aparecem e que cada botão gera o evento esperado.

## 1. Caminho do sinal

```
botão (fecha para o GND)
  → GPIO da Pi (pull-up interno, nível baixo = pressionado)
  → driver gpio-keys (kernel Linux, configurado pelo overlay)
  → /dev/input/eventN (scancode Linux, ex.: 304)
  → EventHub/InputReader do Android
  → KeyLayout (.kl): scancode → KeyCode Android (ex.: BUTTON_A)
  → aplicativo / emulador
```

A tabela completa, ponto a ponto, está em [`pinagem.md`](pinagem.md).

## 2. `gpio-keys`

O driver `gpio-keys` transforma cada GPIO em uma tecla. Cada botão é um nó filho com:

| Propriedade | Significado |
|---|---|
| `label` | Nome legível do botão (aparece em logs). |
| `linux,code` | Código de evento Linux gerado (ex.: 103 = `KEY_UP`, 304 = `BTN_SOUTH`). |
| `gpios` | `<&gpio N 1>`: GPIO N com polaridade `GPIO_ACTIVE_LOW` (valor 1), porque o botão liga o pino ao GND. |

No nó pai:

| Propriedade | Significado |
|---|---|
| `compatible = "gpio-keys"` | Seleciona o driver. |
| `label` | **Nome do dispositivo de entrada** (`fliperama-p1`, `fliperama-p2`). É por esse nome que o Android escolhe o KeyLayout. |
| `pinctrl-0` | Grupo de pinos com função de entrada e **pull-up** (`brcm,pull = <2>`), definido no `fragment@0` do overlay. |

Há **dois nós `gpio-keys`**, um por jogador. Num dispositivo único, o UP do Player 1 e o UP do Player 2 teriam o mesmo código e o Android não saberia quem apertou.

### Mapa de códigos usado

| Botão | `linux,code` | Constante Linux |
|---|---|---|
| UP / DOWN / LEFT / RIGHT | 103 / 108 / 105 / 106 | `KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT` |
| A | 304 | `BTN_SOUTH` |
| B | 305 | `BTN_EAST` |
| C | 307 | `BTN_NORTH` |
| D | 308 | `BTN_WEST` |
| START | 315 | `BTN_START` |

## 3. `gpio-shutdown`

**Ainda não definido neste projeto.** O botão interno de desligamento seguro precisa de um pino, e os esquemáticos atuais não o incluem.

- O firmware da Raspberry Pi traz o overlay `gpio-shutdown`, ativado no `config.txt` como `dtoverlay=gpio-shutdown,gpio_pin=N,active_low=1,gpio_pull=up`. O pino padrão é o **GPIO3 (pino 5)**, que está livre nos dois esquemáticos.
- Cabe conferir se esse overlay existe entre os `.dtbo` do kernel usado pelo AOSP (`$(KERNEL_PATH)/overlays`).
- No Android, o evento `KEY_POWER` passa pelo tratamento de tecla de energia (menu de energia ou suspensão), e **não** pelo desligamento direto do Linux. O comportamento precisa ser testado na placa antes de ser documentado como "desligamento seguro".

## 4. KeyLayout (`.kl`)

O projeto usa, por enquanto, o `device/brcm/rpi4/keylayout/Generic.kl`. Pelo padrão do AOSP, esse arquivo traduz os scancodes acima para:

| Scancode | KeyCode Android |
|---|---|
| 103, 108, 105, 106 | `DPAD_UP` (19), `DPAD_DOWN` (20), `DPAD_LEFT` (21), `DPAD_RIGHT` (22) |
| 304, 305 | `BUTTON_A` (96), `BUTTON_B` (97) |
| 307, 308 | `BUTTON_X` (99), `BUTTON_Y` (100) |
| 315 | `BUTTON_START` (108) |

**Conferir no projeto:**

```bash
grep -nE "key (103|105|106|108|304|305|307|308|315) " device/brcm/rpi4/keylayout/Generic.kl
```

Um `.kl` próprio só é necessário se algum código precisar de mapeamento diferente. Nesse caso, o arquivo deve se chamar `fliperama-p1.kl` / `fliperama-p2.kl` (nome do dispositivo, igual ao `label` do overlay) e ser instalado em `/vendor/usr/keylayout/`.

Nota de nomes: os botões do esquemático são **C** e **D**, e o Android os recebe como `BUTTON_X` e `BUTTON_Y`.

## 5. Compilar e carregar o `.dtbo`

Compilar (pacote `device-tree-compiler`):

```bash
dtc -@ -I dts -O dtb -o fliperama-keys.dtbo hardware/dts/fliperama-keys.dts
```

Teste direto no cartão SD, sem refazer a imagem:

1. Copie `fliperama-keys.dtbo` para a pasta `overlays/` da partição de boot (FAT).
2. No `config.txt` da partição de boot, adicione:
   ```
   dtoverlay=fliperama-keys
   ```
3. Se o P2 START continuar no GPIO14, comente `enable_uart=1` nesse teste.
4. Reinicie e valide com [`diagnostico.md`](diagnostico.md).

Integração à imagem: o `device/brcm/rpi4/mkbootimg.mk` copia `device/brcm/rpi4/boot/*` e `$(KERNEL_PATH)/overlays/*` para a partição de boot. Para o overlay entrar na imagem, é preciso fazer essa regra copiar o `.dtbo` do projeto e incluir a linha `dtoverlay=` no `config.txt`. Isso faz parte da issue #12.

## 6. Pendências

- Validar o overlay em hardware (dois dispositivos, todos os botões).
- Decidir o P2 START (GPIO14 × console serial).
- Definir pino e comportamento do `gpio-shutdown` e dos botões de serviço.
- Integrar o `.dtbo` ao build (issue #12) e, se necessário, o `.kl` (issue #17).
