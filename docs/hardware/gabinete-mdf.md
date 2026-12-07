# Gabinete Físico Arcade em MDF (BN-08 / Issue #16)

- **Issue:** #16 — Construir gabinete físico arcade em MDF
- **Código:** `BN-08`
- **Janela:** 08/12 a 13/12 (Esforço estimado: 4 dias)
- **Pré-requisitos:** Issue #9 (Projeto estrutural em MDF) e Issue #10 (Chicote elétrico em bancada)
- **Gatilho de contingência (11/12):** Concluir prioritariamente a caixa fechada do Control Deck duplo com eletrônica embarcada e saída HDMI externa para os testes integrados de 14/12–15/12.

## 1. Base Dimensional e Adaptações Estruturais
- **Referência base:** Caixa controle arcade dupla Romer Games (`690 mm × 240 mm × 100 mm`, 18 furos).
- **Chapas:** MDF de `15 mm` nas paredes laterais, frontal e traseira (com reforços internos e pré-furação para evitar rachaduras); MDF de `6 mm` no tampo superior e na base inferior.
- **Ancoragem e manutenção:**
- Fixação da **Raspberry Pi 4B** em espaçadores isolantes de nylon (`M2.5`).
- Acesso preservado ao cartão **microSD** e ao **botão interno de desligamento seguro**.
- Chicote ancorado ao MDF com abraçadeiras/fixadores e *service loop*, **sem** sustentar peso ou tração no header GPIO de 40 pinos.
- Alívio de tração mecânica para alimentação e saída HDMI (extensor/conector fixado no gabinete).
- Ventilação passiva e fixação das caixas acústicas e manches/botões sem folgas estruturais.

## 2. Plano de Corte (mm)
- **Tampo superior (1x):** `690 × 240` (6 mm) — 18 furos (2 manches, 12 botões de ação, 2 Start, 2 serviço) e furação dos manches.
- **Base inferior (1x):** `690 × 240` (6 mm) — pés de borracha e ventilação.
- **Parede frontal (1x):** `660 × 88` (15 mm).
- **Parede traseira (1x):** `660 × 88` (15 mm) — recortes para energia, saída HDMI, botão de desligamento seguro e acesso ao microSD.
- **Laterais (2x):** `240 × 88` (15 mm) — áudio/acabamento conforme layout escolhido.

## 3. Sequência de Montagem e Validação
1. Cortar chapas de MDF e executar furação de precisão do painel superior e recortes traseiros.
2. Montar a estrutura mecânica garantindo rigidez e zero folga sob esforço de dois jogadores.
3. Instalar manches, botões, caixas acústicas, botão de desligamento seguro, fonte e Raspberry Pi 4B sobre espaçadores isolantes.
4. Passar o chicote validado na issue #10, ancorar ao MDF com alívio de tração e executar teste de continuidade pós-montagem.
