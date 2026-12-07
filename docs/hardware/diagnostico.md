# Diagnóstico de hardware

Comandos rápidos para localizar em qual camada está um problema de entrada ou de temperatura. Execute-os em ordem: **kernel → Android → térmica**.

Acesso ao Android: `adb shell` (alguns comandos precisam de `adb root`).

## 1. Kernel: o overlay foi carregado?

```bash
adb shell dmesg | grep -iE "gpio|input|fliperama"
adb shell cat /proc/device-tree/fliperama-p1/label
adb shell cat /sys/kernel/debug/gpio        # estado de cada GPIO (precisa de root e debugfs)
```

- Se `/proc/device-tree/fliperama-p1` não existir, o `.dtbo` não foi carregado: confira `dtoverlay=fliperama-keys` no `config.txt` e o arquivo em `overlays/`.
- Em `debugfs/gpio`, um botão ligado e solto deve aparecer como `in  hi` (pull-up) e, pressionado, como `in  lo`.

## 2. Eventos de entrada

```bash
adb shell getevent -pl          # dispositivos e códigos que cada um suporta
adb shell getevent -lt          # eventos ao vivo, com nome e horário (Ctrl+C para sair)
```

Esperado em `getevent -pl`: dois dispositivos, `fliperama-p1` e `fliperama-p2`, com os códigos `KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT`, `BTN_SOUTH`, `BTN_EAST`, `BTN_NORTH`, `BTN_WEST` e `BTN_START`.

Ao apertar um botão, `getevent -lt` deve mostrar uma linha `DOWN` e outra `UP`, com o dispositivo certo. Por exemplo, o botão A do Player 1 gera `BTN_SOUTH` em `fliperama-p1`.

O `evtest` só existe se estiver incluído na imagem. No Android, use `getevent`.

## 3. O Android mapeou o KeyCode?

```bash
adb shell dumpsys input
```

Procure o bloco de cada dispositivo (`fliperama-p1`, `fliperama-p2`) e confira:

- `Classes`: o dispositivo foi reconhecido como teclado/gamepad.
- `KeyLayoutFile`: qual `.kl` foi aplicado (por exemplo `Generic.kl`).

Para ver o KeyCode que chega ao aplicativo, use um aplicativo de teste de controle (gamepad tester) e compare o botão exibido com a coluna *Android KeyCode* da [tabela](pinagem.md).

## 4. Leitura térmica

```bash
adb shell cat /sys/class/thermal/thermal_zone0/temp     # milésimos de °C (ex.: 52000 = 52 °C)
adb shell dumpsys thermalservice
adb shell vcgencmd measure_temp                          # só se o vcgencmd estiver na imagem
adb shell vcgencmd get_throttled                         # 0x0 = sem limitação
```

Faça a leitura com o gabinete **fechado** e com o emulador rodando por alguns minutos. A Pi 4 começa a reduzir o clock perto de 80 °C.

## 5. Tabela de sintomas

| Sintoma | Verifique |
|---|---|
| Nenhum dispositivo `fliperama-*` em `getevent -pl` | Overlay não carregou: `config.txt`, arquivo em `overlays/`, `dmesg`. |
| Dispositivo aparece, mas um botão não gera evento | Continuidade do fio ao GND e ao pino (multímetro), GPIO da [tabela](pinagem.md) e `debugfs/gpio`. |
| Evento chega, mas o jogo ignora o botão | `dumpsys input` (`KeyLayoutFile`) e o mapeamento do emulador. |
| P2 START não funciona | Conflito do GPIO14 com a UART (`enable_uart=1`). |
| Botão dispara sozinho ou várias vezes | Fio solto, mau contato ou ruído; considerar `debounce-interval` no nó do botão. |
| Reinícios ou travamentos | Fonte de 5 V, cabo de energia e temperatura (`get_throttled`). |
