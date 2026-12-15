# prebuilt/

Arquivos **pré-compilados ou prontos** que entram na imagem final sem passar por
compilação: binários de terceiros, firmwares, fontes, imagens de boot/splash e
demais assets do fliperama.

Como incluir na imagem, em `aosp_rpi4_fliperama.mk`:

```make
PRODUCT_COPY_FILES += \
    $(LOCAL_FLIPERAMA_PATH)/prebuilt/meu_arquivo:$(TARGET_COPY_OUT_VENDOR)/etc/meu_arquivo
```

> Nada de ROMs, BIOS ou qualquer conteúdo com direitos autorais de terceiros
> deve ser versionado aqui.
