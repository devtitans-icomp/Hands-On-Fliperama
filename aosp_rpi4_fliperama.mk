# SPDX-License-Identifier: Apache-2.0
#
# Produto aosp_rpi4_fliperama — Hands-On-Fliperama.
#
# Cada bloco abaixo é um ponto de inclusão isolado. Ao adicionar algo ao
# projeto, mexa apenas no bloco correspondente (veja a seção 5 do README.md).

# Raiz deste repositório dentro da árvore do AOSP.
LOCAL_FLIPERAMA_PATH := device/Hands-On-Fliperama

# ------------------------------------------------------------------ base
# Herda a configuração base da Raspberry Pi 4 (Raspberry Vanilla AOSP 14)
$(call inherit-product, device/brcm/rpi4/aosp_rpi4.mk)

# Namespace Soong para os módulos deste repositório (overlays, debloat, apps, serviços)
PRODUCT_SOONG_NAMESPACES += $(LOCAL_FLIPERAMA_PATH)

# -------------------------------------------------------------- packages
# Módulos Soong/Make deste repositório que entram na imagem:
# overlays RRO (overlay/) e apps/serviços próprios (packages/).
PRODUCT_PACKAGES += \
    FliperamaFrameworkOverlay \
    FliperamaRetroArch \
    FliperamaKioskLauncher

# --------------------------------------------------------------- debloat
# Remoção de APKs do AOSP base, via `overrides` em packages/FliperamaDebloat.
$(call inherit-product, $(LOCAL_FLIPERAMA_PATH)/debloat.mk)

# ----------------------------------------------------------- propriedades
# Chaves ro.* / persist.* aplicadas na partição /vendor.
$(call inherit-product, $(LOCAL_FLIPERAMA_PATH)/props.mk)

# ------------------------------------------------------------ copy files
# Arquivos copiados crus para a imagem. Um bloco por diretório:
#   prebuilt/  — binários, firmwares, fontes e assets prontos
#   config/    — XMLs de configuração (permissions, media, audio, apps)
#   keylayout/ — mapeamento dos controles do fliperama (*.kl, *.kcm)
#   init/      — scripts .rc do init (a sepolicy vai em BOARD_VENDOR_SEPOLICY_DIRS)
# Veja o README.md de cada diretório.

# Pré-concede as permissões de runtime do emulador, para que ele não abra o
# diálogo do PermissionController no primeiro boot (não há touch nem teclado
# para responder). Ver docs/alto-nivel/decisoes.md, AD-06.
PRODUCT_COPY_FILES += \
    $(LOCAL_FLIPERAMA_PATH)/config/default-permissions/fliperama-emulador.xml:system/etc/default-permissions/fliperama-emulador.xml

# Outros exemplos:
#
# PRODUCT_COPY_FILES += \
#     $(LOCAL_FLIPERAMA_PATH)/config/permissions/fliperama.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/fliperama.xml
#
# PRODUCT_COPY_FILES += \
#     $(LOCAL_FLIPERAMA_PATH)/keylayout/Vendor_0079_Product_0006.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/Vendor_0079_Product_0006.kl
#
# PRODUCT_COPY_FILES += \
#     $(LOCAL_FLIPERAMA_PATH)/init/init.fliperama.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.fliperama.rc

# ---------------------------------------------------------- identificação
# Mantém PRODUCT_DEVICE := rpi4 para reaproveitar BoardConfig.mk e rpi4-mkimg.sh
PRODUCT_DEVICE := rpi4
PRODUCT_NAME := aosp_rpi4_fliperama
PRODUCT_BRAND := Raspberry
PRODUCT_MODEL := Pi 4 Fliperama
PRODUCT_MANUFACTURER := Raspberry
