# Aumenta a particao super: o RetroArch universal (190 MB) nao cabe no tamanho padrao
BOARD_SUPER_PARTITION_SIZE := 3229614080
BOARD_EMULATOR_DYNAMIC_PARTITIONS_SIZE := 3221225472

# Aumenta a particao super: o RetroArch universal (190 MB) nao cabe no tamanho padrao
BOARD_SUPER_PARTITION_SIZE := 3229614080
BOARD_EMULATOR_DYNAMIC_PARTITIONS_SIZE := 3221225472

$(call inherit-product, device/generic/goldfish/64bitonly/product/sdk_phone64_x86_64.mk)

PRODUCT_SOONG_NAMESPACES += device/Hands-On-Fliperama

$(call inherit-product, device/Hands-On-Fliperama/debloat.mk)
$(call inherit-product, device/Hands-On-Fliperama/props.mk)

PRODUCT_PACKAGES += FliperamaFrameworkOverlay

PRODUCT_NAME := aosp_emu_fliperama
PRODUCT_PACKAGES += RetroArch
