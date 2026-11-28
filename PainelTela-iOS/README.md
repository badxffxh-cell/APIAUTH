# Painel de Tela (iOS)

Um painel de controle de tela para iPhone, no estilo dos painéis de controle de placa de vídeo:
taxa de atualização (Hz), cor/OLED, brilho, animações e perfis — com uma tela de
**confirmação** que mostra o estado atual e quem consegue alterar cada ajuste.

SwiftUI · iOS 17+ · iPhone e iPad · sem bibliotecas externas · só APIs públicas (passa na App Store).

## Como abrir e rodar

1. Num Mac com **Xcode 16 ou mais novo**, abra `PainelTela.xcodeproj`.
   (Alternativa: `brew install xcodegen && xcodegen generate` usando o `project.yml`.)
2. Em *Signing & Capabilities*, escolha seu **Team** (um Apple ID grátis serve) e, se precisar,
   troque o Bundle ID `com.example.paineltela`.
3. Conecte o iPhone, selecione-o como destino e rode (⌘R).

> Use um iPhone de verdade: o simulador não tem ProMotion, HDR nem brilho real.

## O que o app faz

| Tela | Recursos |
|---|---|
| **Taxa de atualização** | Hz máximo, ProMotion, Modo Pouca Energia, temperatura; teste de fluidez com medidor de FPS ao vivo e alvo de 24 a 120 Hz; detecta quando o sistema trava em 60 Hz |
| **Cor e OLED** | Tipo de painel, gama P3/sRGB, headroom HDR/EDR, modo “preto absoluto”, prévia de vibrância/contraste, comparação P3 x sRGB e 12 padrões de teste em tela cheia (preto OLED, burn-in, uniformidade, banding, black crush, pixels presos, nitidez) |
| **Brilho** | Controle do brilho real, predefinições, “manter tela acesa”, informações de HDR |
| **Animações** | Estado de Reduzir Movimento e afins; laboratório com curva e velocidade de animação |
| **Perfis** | Desempenho, Equilibrado, Bateria, Cinema, Noturno. Aplicam brilho/Hz na hora e podem disparar um atalho do app Atalhos para mudar ajustes do sistema e voltar ao app |
| **Confirmação** | Relatório do aparelho + mapa de todos os ajustes de tela do iOS, exportável |

## Confirmação das opções de configuração do iPhone

O iOS isola os apps: **nenhum app da App Store muda Hz, cor ou animação do sistema inteiro**.
O Painel faz o máximo que a Apple permite, em três níveis:

- **Este app**: muda direto.
- **Via Atalhos**: o Painel dispara um atalho seu do app Atalhos, que faz a mudança.
- **Só em Ajustes**: a Apple não libera nem para atalhos.

| Ajuste | Onde fica no iPhone | Quem altera | App lê? |
|---|---|---|---|
| Hz dentro do app (10–120) | Painel › Taxa de atualização | Este app | Sim |
| Limitar Taxa de Quadros (trava em 60 Hz) | Acessibilidade › Movimento | Só em Ajustes | Parcial (pelo FPS) |
| Modo Pouca Energia (limita a 60 Hz) | Bateria | Via Atalhos | Sim |
| Brilho | Tela e Brilho | Este app | Sim |
| Brilho Automático | Acessibilidade › Tela e Tamanho do Texto | Só em Ajustes | Não |
| Reduzir Ponto Branco | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos | Não |
| Aparência Clara/Escura | Tela e Brilho | Via Atalhos | Sim |
| True Tone | Tela e Brilho | Via Atalhos | Não |
| Night Shift | Tela e Brilho | Via Atalhos | Não |
| Filtros de Cor (Matiz, cinza…) | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos | Parcial |
| Inversão Inteligente/Clássica | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos | Sim |
| Aumentar Contraste | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos | Sim |
| Reduzir Transparência | Acessibilidade › Tela e Tamanho do Texto | Via Atalhos | Sim |
| Tamanho do Texto | Tela e Brilho | Via Atalhos | Sim |
| Tela Sempre Ativa | Tela e Brilho | Só em Ajustes | Não |
| Zoom da Tela (escala) | Tela e Brilho | Só em Ajustes | Parcial |
| Bloqueio Automático | Tela e Brilho | Só em Ajustes | Não |
| Reduzir Movimento | Acessibilidade › Movimento | Via Atalhos | Sim |
| Preferir Transições Cruzadas | Acessibilidade › Movimento | Só em Ajustes | Sim |
| Velocidade das animações do sistema | — | Não existe no iOS | — |
| Calibração de cor / vibrância global | — | Não existe no iOS | — |
| HDR / EDR | Automático | O iOS gerencia | Sim |

Os nomes das ações do app Atalhos podem variar um pouco entre versões do iOS.

## Estrutura

```
PainelTela/
  App/          ponto de entrada e navegação (barra lateral estilo painel de controle)
  Core/         leitura da tela (DisplayMonitor), modelo, perfis, mapa de ajustes, links do sistema
  Components/   cartões e linhas reutilizáveis
  Features/     RefreshRate, Color, Brightness, Animation, Profiles, Report
Support/Info.plist   CADisableMinimumFrameDurationOnPhone (libera 120 Hz) e esquema paineltela://
```
