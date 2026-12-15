# keylayout/

Mapeamento dos **controles do fliperama** (joysticks e botões USB/GPIO) para os
keycodes do Android.

- `*.kl`  — key layout: traduz o código de tecla do kernel (`KEY_*`, `BTN_*`)
            para o keycode do Android (`BUTTON_A`, `DPAD_UP`, ...).
- `*.kcm` — key character map: define o comportamento de digitação do teclado.

O nome do arquivo precisa casar com o dispositivo de entrada: `Vendor_XXXX_Product_YYYY.kl`
(veja o nome real em `dumpsys input` ou em `/proc/bus/input/devices` na placa).

Como instalar, em `aosp_rpi4_fliperama.mk`:

```make
PRODUCT_COPY_FILES += \
    $(LOCAL_FLIPERAMA_PATH)/keylayout/Vendor_0079_Product_0006.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/Vendor_0079_Product_0006.kl
```
