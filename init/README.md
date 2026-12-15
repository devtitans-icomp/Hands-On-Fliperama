# init/

Scripts de **init** (`*.rc`) e política **SELinux** (`sepolicy/`) do produto.

- `*.rc` — serviços e ações do `init` do Android (ex.: subir um serviço do
  fliperama no boot, ajustar permissões de `/dev/input/*`).
- `sepolicy/` — regras SELinux dos serviços criados aqui.

Como instalar um `.rc`, em `aosp_rpi4_fliperama.mk`:

```make
PRODUCT_COPY_FILES += \
    $(LOCAL_FLIPERAMA_PATH)/init/init.fliperama.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.fliperama.rc
```

Como registrar a sepolicy, em `aosp_rpi4_fliperama.mk`:

```make
BOARD_VENDOR_SEPOLICY_DIRS += $(LOCAL_FLIPERAMA_PATH)/init/sepolicy
```

> Veja a seção 5-C do `README.md` da raiz: novos apps e serviços são declarados
> em `PRODUCT_PACKAGES`; este diretório guarda só o que o `init` carrega.
