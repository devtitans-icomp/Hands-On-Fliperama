# config/

Arquivos de **configuração do produto** copiados para o sistema, que não são
propriedades (`props.mk`) nem recursos de overlay (`overlay/`).

Exemplos típicos: `permissions/*.xml` (features declaradas do dispositivo),
`media_profiles.xml`, `audio_policy_configuration.xml`, arquivos de configuração
de apps do fliperama.

Como instalar, em `aosp_rpi4_fliperama.mk`:

```make
PRODUCT_COPY_FILES += \
    $(LOCAL_FLIPERAMA_PATH)/config/permissions/fliperama.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/fliperama.xml
```
