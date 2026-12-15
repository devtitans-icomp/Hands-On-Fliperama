# Registro de decisões técnicas — trilha de Alto Nível

Cada entrada registra **um problema encontrado**, as opções consideradas, o que
foi decidido e **por quê**. Serve para que a decisão possa ser contestada depois
com conhecimento de causa, em vez de ser arqueologia de commit.

Formato: `AD-<n>`. A data é a da decisão.

---

## AD-01 — `meson` é bloqueado pelo PATH restrito do Soong

**Data:** 04/12/2026 · **Afeta:** build de qualquer máquina · **Issues:** #1, #5

### Problema
O build quebra em 59% com `"meson" is not allowed to be used`. O Soong tem um
interpositor de PATH (`build/soong/ui/build/paths/config.go`) que só deixa passar
uma lista fechada de 37 binários do host. `meson` não está nela.

A seção 2 do README manda `sudo pip3 install meson`, que instala em
`/usr/local/bin`. O `external/mesa3d/android/mesa3d_cross.mk:87` prepende
exatamente `/usr/bin:/usr/local/bin` ao PATH, e é por isso que funciona para quem
usou `sudo`. Quem instalou sem `sudo` cai em `~/.local/bin`, que o Soong recusa.

### Opções
1. `sudo pip3 install meson` — reinstalar em `/usr/local/bin`.
2. `TEMPORARY_DISABLE_PATH_RESTRICTIONS=true` — obsoleto no AOSP 14, aborta o build.
3. Acrescentar `meson` à allowlist do Soong e versionar isso como patch.

### Decisão
**Opção 3.** `patches/build__soong.patch` acrescenta `meson` e `mcopy` à allowlist.

### Por quê
A opção 1 exige `sudo` em toda máquina do time, e nesta aqui não há `sudo` sem
senha. A opção 2 não existe mais no 14. A opção 3 é a única que funciona igual
para todo mundo e que o `scripts/apply_patches.sh` reaplica sozinho depois de um
`repo sync --force-sync`, que é justamente quando a modificação se perderia.

### Consequência
Quem rodar `apply_patches.sh` passa a ter o patch aplicado automaticamente.
Quem não rodar continua quebrando em 59%.

---

## AD-02 — `mtools` falta na lista de pacotes do README

**Data:** 04/12/2026 · **Afeta:** build de qualquer máquina · **Issues:** #1

### Problema
O build vai até **99%** e quebra com `mcopy: command not found`. Pior: o
`boot.img` **é criado mesmo assim**, como partição FAT vazia — o arquivo existe,
tem 134 MB, e não tem kernel dentro. Quem não conferir o conteúdo vai gravar um
cartão que não dá boot e procurar o defeito no lugar errado.

A causa é o `device/brcm/rpi4/mkbootimg.mk:27`, que usa `mcopy` para popular a
partição de boot. A seção 2 do README lista `dosfstools` mas não lista `mtools`.

### Opções
1. Tratar como problema de máquina e instalar localmente.
2. Corrigir a lista de pacotes do README para o time inteiro.

### Decisão
**As duas.** Aqui o `mcopy` foi instalado em `~/bin` via `apt-get download mtools`
+ `dpkg-deb -x`, porque não há `sudo` sem senha nesta máquina. A correção do
README é a parte que importa para os outros cinco.

### Por quê
É um erro de documentação que custa ~2 h de compilação para cada pessoa que
bater nele, e o sintoma (imagem vazia que parece válida) é enganoso.

### Como conferir que o seu `boot.img` está bom
```bash
mdir -i out/target/product/rpi4/boot.img ::
```
Tem que listar `Image`, `*.dtb`, `start4.elf`, `config.txt`, `overlays/`.
Se listar vazio, falta `mtools`.

---

## AD-03 — diretórios vazios não entram no Git

**Data:** 04/12/2026 · **Afeta:** estrutura do repo · **Issues:** #5

### Problema
O critério 2 da #5 pede `prebuilt/`, `keylayout/`, `config/` e `init/`
"criados e versionados". O Git não versiona diretório vazio.

### Opções
1. `.gitkeep` vazio em cada um.
2. `README.md` em cada um explicando o que entra ali.

### Decisão
**Opção 2.**

### Por quê
`.gitkeep` resolve o Git e não resolve a dúvida de quem abrir a pasta. Cada
`README.md` traz a linha de `PRODUCT_COPY_FILES` correspondente, então a
convenção fica escrita no lugar onde ela é usada. Custa o mesmo.

---

## AD-04 — onde o RetroArch pode ser homologado

**Data:** 15/12/2026 · **Afeta:** #7 · **Issues:** #7, #22

### Problema
Em 04/12 foi compilado o alvo `sdk_phone64_x86_64-ap2a-userdebug` para testar a
imagem sem a placa. Ele **não serve** para a #7, e o motivo é de arquitetura:

```
emu64x:  ro.product.cpu.abilist = x86_64          (tradução ARM: 0 ocorrências)
rpi4:    ro.product.cpu.abilist = arm64-v8a, armeabi-v7a, armeabi
```

O RetroArch homologado é `arm64-v8a`. Não instala nem roda numa imagem x86_64 sem
`ndk_translation`, que não existe no AOSP puro.

### Correção de 15/12, depois de inspecionar o APK

O raciocínio acima sobre ABI **estava errado** e fica registrado para não se
repetir. O `aapt2 dump badging` mostra que o arquivo chamado
`RetroArch_aarch64.apk` é na verdade um APK gordo:

```
native-code: 'arm64-v8a' 'x86_64'
   lib/arm64-v8a  20 MB
   lib/x86_64     21 MB
```

Ou seja, ele **roda sim** numa imagem x86_64 — o PackageManager escolhe a ABI
compatível. A conclusão sobre a #7 não muda, mas o motivo é outro.

### Opções
1. Compilar `sdk_phone64_arm64` para ter um alvo ARM sob QEMU.
2. Homologar direto na Raspberry Pi 4B.
3. Usar a imagem x86_64 já compilada em 04/12 só para a parte de navegação.

### Decisão
**Opção 2 para fechar a #7.** A opção 3 passa a valer para os critérios que não
dependem do hardware.

### Por quê
Três dos cinco critérios da #7 dizem literalmente "diretamente na Raspberry
Pi 4B": 60 FPS constantes, áudio sincronizado e 2 controles independentes.
Nenhum emulador responde por GPU, latência de áudio ou entrada física — declarar
homologado em cima de QEMU seria mentira no relatório.

Os outros dois critérios (navegação só por `KeyEvents` e mapeamento dos caminhos
de configuração) não dependem da placa, e aí a opção 3 é de graça: a imagem
x86_64 já existe desde 04/12 e o APK roda nela.

A opção 1 foi descartada por custo: mais ~2 h de build e ~50 GB de disco para
obter, sob QEMU, menos do que a placa real entrega.

### Consequência
A #7 não fecha sem a placa, e isso precisa estar explícito no relatório da
entrega. O build x86_64 de 04/12 serve para validar navegação.

---

## AD-05 — o APK do RetroArch (175 MB) não cabe no GitHub

**Data:** 15/12/2026 · **Afeta:** #22, #30 · **Issues:** #22

### Problema
A #22 manda integrar o APK `arm64-v8a` em `device/Hands-On-Fliperama/packages/`.
O `RetroArch_aarch64.apk` 1.22.2 tem **175,4 MB**. O GitHub **rejeita no push**
qualquer arquivo acima de 100 MB. Commitar o APK simplesmente não funciona.

A #30 ainda exige "imagem gerada de forma 100% reproduzível a partir do
repositório", então também não dá para cada um baixar a versão que quiser.

### Opções
1. Git LFS no repositório.
2. Script de fetch com versão fixada e checksum SHA-256; APK no `.gitignore`.
3. Não versionar nada e cada um se vira.

### Decisão
**Opção 2.** `scripts/fetch_emulador.sh` baixa a versão exata e confere o SHA-256;
o APK fica em `prebuilt/emulador/` e no `.gitignore`.

### Por quê
A opção 1 exige habilitar LFS no repositório da organização (precisa de admin) e
consome cota da conta — não dá para garantir isso a dois dias da entrega, e se
falhar, falha no push de todo mundo. A opção 3 quebra a reprodutibilidade que a
#30 exige.

A opção 2 dá o mesmo resultado prático: o repositório fixa **qual** APK, o
checksum garante que é **o mesmo byte a byte**, e o build continua reproduzível
a partir do repo. O que não fica no Git é só o binário em si.

### Consequência
Quem clonar precisa rodar `scripts/fetch_emulador.sh` uma vez antes de compilar.
Está documentado no README e o build falha com mensagem explícita se o APK não
estiver lá.


---

## AD-06 — o RetroArch não precisa ser app privilegiado

**Data:** 15/12/2026 · **Afeta:** #22 · **Issues:** #22

### Problema
O parecer técnico da #22 alerta que um app em `/system/priv-app` exige uma
allowlist explícita em `privapp-permissions-<nome>.xml` para cada permissão
privilegiada, sob pena de o `PermissionManagerService` abortar o boot em
bootloop. O parecer assume que o emulador será privilegiado.

Ao inspecionar o APK homologado, o quadro é outro:

```
$ aapt2 dump permissions RetroArch_aarch64.apk
package: com.retroarch.aarch64
uses-permission: android.permission.WRITE_EXTERNAL_STORAGE
uses-permission: android.permission.READ_EXTERNAL_STORAGE
uses-permission: android.permission.INTERNET
uses-permission: android.permission.VIBRATE
```

São quatro permissões e **nenhuma é `signature|privileged`**. `INTERNET` e
`VIBRATE` são normais, concedidas na instalação. As duas de armazenamento são de
runtime.

### Opções
1. Instalar como `privileged: true` e gerar um `privapp-permissions-fliperama.xml`.
2. Instalar como app de sistema comum em `/system/app` e pré-conceder apenas as
   duas permissões de runtime via `default-permissions`.

### Decisão
**Opção 2.** `privileged: false` no `Android.bp` e
`config/default-permissions/fliperama-emulador.xml` concedendo
`READ_EXTERNAL_STORAGE` e `WRITE_EXTERNAL_STORAGE` com `fixed="true"`.

### Por quê
A allowlist de privapp existe para permissões privilegiadas, e não há nenhuma
aqui: o XML sairia vazio. Instalar como privilegiado sem necessidade só
acrescenta o modo de falha que o próprio parecer da issue descreve — bootloop no
`PermissionManagerService` — em troca de nada.

O objetivo real do critério ("primeira abertura sem caixas de diálogo de
permissão") é atendido pelo `default-permissions`, que é o mecanismo certo para
permissão de runtime, privilegiado ou não.

### Consequência
Não existe `privapp-permissions-fliperama.xml` neste repositório, e isso é
intencional. Se algum dia o emulador for trocado por um que declare permissões
privilegiadas, esta decisão precisa ser reaberta.

---

## AD-07 — o `FallbackHome` fica na imagem

**Data:** 15/12/2026 · **Afeta:** #24, #19 · **Issues:** #24

### Problema
A #24 sugere `overrides: ["Launcher3QuickStep", "FallbackHome"]` no launcher
kiosk, com a ressalva de manter o `FallbackHome` se ele for exigido antes do
desbloqueio de credencial.

Com FBE (`fileencryption`), entre o boot e o `ACTION_USER_UNLOCKED` só activities
`directBootAware="true"` respondem a `CATEGORY_HOME`. Se nada responder, o
`ActivityManagerService` não resolve a tela inicial e o Android trava em tela
preta.

### Opções
1. Remover os dois e confiar no `directBootAware="true"` do nosso launcher.
2. Remover só o `Launcher3QuickStep` e deixar o `FallbackHome`.

### Decisão
**Opção 2.**

### Por quê
A opção 1 economiza um APK minúsculo e, em troca, coloca todo o boot dependendo
de o nosso launcher estar correto no primeiro teste — numa entrega em que não
temos a placa aqui para verificar antes. O `FallbackHome` é justamente a rede de
segurança do AOSP para essa janela: ele tem prioridade negativa no
`intent-filter`, então não disputa o `HOME` com o nosso launcher nem provoca a
tela de "escolher app inicial".

O que ele renderiza é uma tela vazia que dura milissegundos. O ganho de removê-lo
é estético e invisível; o custo de errar é o fliperama não bootar na
apresentação.

### Correção de 15/12, depois de compilar a imagem

A decisão continua valendo, mas o raciocínio tinha um erro de fato que importa.

**`FallbackHome` não é um módulo separado.** Não existe APK com esse nome para
pôr ou tirar de `overrides`. Ele é uma activity *dentro do Settings*:

```
packages/apps/Settings/AndroidManifest.xml:3410
    <activity android:name=".FallbackHome"
              android:taskAffinity="com.android.settings.FallbackHome"
```

Ou seja, `overrides: ["FallbackHome"]`, como a #24 sugere, não teria efeito
nenhum — não há módulo com esse nome.

Conferindo na imagem compilada: `Launcher3QuickStep` saiu (0 ocorrências em
`installed-files.txt`), e `Settings.apk` continua lá com 71 MB, então a rede de
segurança do Direct Boot está presente.

### Consequência
Muda de quem é o cuidado. A #19 (debloat) **não pode remover o `Settings`**, e
não pelo motivo que ela já dá (acesso técnico de manutenção): removê-lo levaria
junto o `FallbackHome` e com ele a resolução de `CATEGORY_HOME` na janela
anterior ao `ACTION_USER_UNLOCKED`.

O critério da #19 que manda preservar o `Settings` passa a ter um segundo
motivo, mais grave que o primeiro: sem ele, o risco não é perder manutenção, é
não bootar.

---

## AD-08 — o APK do RetroArch não traz nenhum núcleo

**Data:** 15/12/2026 · **Afeta:** #7, #23, #30 · **Issues:** #7, #23

### Problema
O APK de 175 MB **não contém um único núcleo de emulação**. A composição real:

| Conteúdo | Tamanho |
|---|---|
| `assets/database` (banco de dados de ROMs, só metadados) | 168,1 MB |
| `assets/shaders` | 89,0 MB |
| `assets/overlays` (controles de toque na tela) | 28,7 MB |
| `lib/x86_64/libretroarch-activity.so` | 21,3 MB |
| `lib/arm64-v8a/libretroarch-activity.so` | 19,8 MB |

Os arquivos `assets/info/*_libretro.info` são apenas **descrições** de núcleos,
não os núcleos. O RetroArch baixa os `.so` em tempo de execução pelo Core
Updater, que exige internet e navegação por menu.

Num fliperama isso não acontece: pode não haver rede na apresentação, e mesmo
havendo, depender de download no primeiro boot é frágil demais para um
equipamento que tem que ligar e funcionar.

### Decisão
Os núcleos homologados têm que ser **baixados no build e embarcados na imagem**,
junto com a configuração, exatamente como a #23 já prevê em
`/vendor/etc/fliperama/`. O `scripts/fetch_emulador.sh` passa a buscar também os
núcleos, com checksum, na mesma lógica da AD-05.

### Por quê
É a única forma de o primeiro boot abrir o emulador já com jogos disponíveis,
que é o critério da #23. E fecha o critério 5 da #7 ("caminhos de núcleos e ROMs
mapeados"), que estava descrito como se os núcleos já viessem no APK.

### Observação sobre os 175 MB
Para um fliperama, boa parte do APK é peso morto: os 28,7 MB de overlays de
toque não serão usados (não há touch) e os 168 MB de banco de dados servem para
identificar ROMs automaticamente, o que um catálogo fixo de jogos não precisa.
Não vale mexer agora — a partição tem 1001 MB de folga — mas fica registrado
como gordura conhecida caso o espaço aperte.
