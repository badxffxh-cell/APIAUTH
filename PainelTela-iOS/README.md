# Painel de Tela (iOS)

Um painel de controle de tela para iPhone, no estilo do painel de controle de placa de vídeo.
Regra do app: **só tem controle que muda a tela de verdade**. O que o iOS não permite aparece
como “Não existe”, nunca como simulação.

SwiftUI · iOS 17+ · iPhone e iPad · sem bibliotecas externas · só APIs públicas (passa na App Store).

## Como abrir e rodar

1. Num Mac com **Xcode 16 ou mais novo**, abra `PainelTela.xcodeproj`.
   (Alternativa: `brew install xcodegen && xcodegen generate` usando o `project.yml`.)
2. Em *Signing & Capabilities*, escolha seu **Team** (um Apple ID grátis serve) e, se precisar,
   troque o Bundle ID `com.example.paineltela`.
3. Conecte o iPhone, selecione-o como destino e rode (⌘R).

> Use um iPhone de verdade: o simulador não tem ProMotion, HDR nem brilho real.

## Telas

| Tela | O que faz de verdade |
|---|---|
| **Ajustar cores da tela** | Layout do painel de GPU: 1. tela selecionada · 2. modo de precisão (botão **Cor Real** = modo de referência) · 3. brilho real + cada controle de cor ligado ao ajuste real do iOS · imagem de referência (barras SMPTE, escala de cinza, degradê) |
| **Taxa de atualização** | **Hz extremo**: mantém a tela no máximo (120 Hz no ProMotion) enquanto o app está aberto, com **contador real de Hz** e overlay opcional · **checklist Super Smooth** ao vivo · teste de fluidez 24–120 Hz |
| **OLED** | Modo OLED (Aparência Escura no sistema + preto absoluto no app) · **papel de parede #000000** na resolução nativa · testes de burn-in, uniformidade e black crush |
| **Animações** | Estado real de Reduzir Movimento e afins · checklist Super Smooth · laboratório de curvas a 120 Hz |
| **Modos** | Cor Real, Super Smooth, OLED, Bateria, Noturno: o app aplica o que pode e roda um atalho do app Atalhos para o resto, voltando sozinho |
| **Confirmação** | Relatório do aparelho + mapa de todos os ajustes de tela, exportável |

### Cor real

A tela do iPhone sai de fábrica calibrada em Display P3 com branco D65. “Cor real” é desligar o
que altera essa calibração: True Tone, Night Shift, Filtros de Cor, Reduzir Ponto Branco, Inversão
e Aumentar Contraste. O modo **Cor Real** faz isso com um atalho.

### Os atalhos (uma vez só)

Cada modo roda um atalho chamado `Painel <modo>` (ex.: `Painel Cor Real`). Para criar:
app Atalhos › **+** › adicione as ações que a tela “Configurar” do modo lista › renomeie
com o nome exato. O nome pode ser trocado no próprio Painel.

## Confirmação das opções de configuração do iPhone

- **Este app**: muda direto. **Via Atalhos**: o Painel roda um atalho seu que muda.
  **Só em Ajustes**: a Apple não libera nem para atalhos. **Não existe**: o iOS não tem.

| Ajuste | Onde fica no iPhone | Quem altera |
|---|---|---|
| Brilho | Tela e Brilho | Este app |
| Hz extremo (120 Hz no app) | Painel › Taxa de atualização | Este app |
| Preto absoluto / papel de parede #000 | Painel › OLED | Este app |
| Modo Pouca Energia (trava 60 Hz) | Bateria | Via Atalhos |
| Reduzir Movimento | Acessibilidade › Movimento | Via Atalhos |
| True Tone | Tela e Brilho | Via Atalhos |
| Night Shift | Tela e Brilho | Via Atalhos |
| Filtros de Cor (Matiz) | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos (liga/desliga) · valores só em Ajustes |
| Reduzir Ponto Branco | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos (liga/desliga) |
| Aumentar Contraste | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos |
| Aparência Escura | Tela e Brilho | Via Atalhos |
| Inversão Inteligente | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos |
| Papel de parede | Papel de Parede | Via Atalhos |
| Limitar Taxa de Quadros (trava 60 Hz) | Acessibilidade › Movimento | Só em Ajustes (o app detecta medindo) |
| Preferir Transições Cruzadas | Acessibilidade › Movimento | Só em Ajustes |
| Tela Sempre Ativa | Tela e Brilho | Só em Ajustes |
| Brilho Automático | Acessibilidade › Tela e Tamanho do Texto | Só em Ajustes |
| Zoom da Tela | Tela e Brilho | Só em Ajustes |
| 120 Hz fixo no sistema todo | — | Não existe (ProMotion é sempre adaptativo) |
| Vibrância digital | — | Não existe |
| Gama / calibração manual | — | Não existe |
| Velocidade das animações do sistema | — | Não existe |

Os nomes das ações do app Atalhos podem variar um pouco entre versões do iOS.

## Estrutura

```
PainelTela/
  App/          ponto de entrada, navegação, overlay de Hz e avisos
  Core/         leitura da tela, Hz extremo (RefreshRateLock), modos, mapa de ajustes, links do sistema
  Components/   cartões e linhas reutilizáveis
  Features/     Color, RefreshRate, OLED, Animation, Profiles (Modos), Report
Support/Info.plist   CADisableMinimumFrameDurationOnPhone (libera 120 Hz) e esquema paineltela://
```
