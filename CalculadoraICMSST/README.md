# Calculadora ICMS-ST

Programa para Windows que faz a mesma conta da planilha `CALCULO ICMS ST.xlsx`.
Ele já sabe as alíquotas dos 27 estados e escolhe sozinho a alíquota interestadual (7%, 12% ou 4%).

![Tela do programa](docs/tela.png)

## Como usar

1. Baixe o arquivo **`dist/CalculadoraICMSST.exe`** e coloque onde quiser (por exemplo, na Área de Trabalho).
2. Dê dois cliques nele. Não precisa instalar nada, porque ele usa o .NET Framework que já vem no Windows 10 e no 11.
   - Na primeira vez, o Windows pode mostrar *"O Windows protegeu o computador"*. Clique em **Mais informações** e depois em **Executar assim mesmo**. O aviso aparece porque o programa é novo e não tem assinatura digital paga.
3. Escolha o **estado de origem** (de onde sai a nota). O programa guarda essa escolha para as próximas vezes.
4. Escolha o **estado de destino** (o estado do cliente).
5. Na tabela, digite nas colunas **amarelas**:
   - **Valor dos produtos**, e também **Frete** e **IPI** se tiver.
   - **MVA**. Antes, diga se o número que você digita é a MVA **original** (o programa calcula a ajustada) ou a MVA **final**, já ajustada (é o que a planilha usava: 68,5093%).
6. Pronto. Aparecem a Base C. + MVA, o ICMS-ST devido, o ICMS destacado, o **ICMS-ST a pagar** e o **valor total da nota**.
7. O botão **Copiar resumo** copia o cálculo para colar no WhatsApp ou no e-mail.

Para calcular vários produtos com MVAs diferentes na mesma nota, use **+ Adicionar produto**.

## A conta (igual à planilha)

```
ICMS destacado   = (Valor + Frete) × alíquota interestadual
Base C. + MVA    = (Valor + Frete + IPI) × (1 + MVA)
ICMS-ST devido   = Base C. + MVA × alíquota interna do destino
ICMS-ST a pagar  = ICMS-ST devido − ICMS destacado
FCP-ST           = Base C. + MVA × % FCP          (só onde o estado cobra, ex.: RJ 2%)
Total da nota    = Valor + Frete + IPI + ICMS-ST + FCP-ST

MVA ajustada     = [(1 + MVA original) × (1 − alíq. interestadual) ÷ (1 − alíq. interna destino)] − 1
```

Exemplo da planilha: R$ 2.670,00, MVA 68,5093%, 7% / 17% →
Base 4.499,20 · ICMS-ST devido 764,86 · ICMS destacado 186,90 · **ICMS-ST a pagar 577,96** · **Total da nota 3.247,96**.

Alíquota interestadual escolhida pelo programa:

| Situação | Alíquota |
|---|---|
| Saindo de SP, RJ, MG, PR, SC ou RS para Norte, Nordeste, Centro-Oeste ou ES | 7% |
| Outras vendas entre estados | 12% |
| Mercadoria importada (marque a caixinha) | 4% |
| Venda dentro do mesmo estado | alíquota interna do estado |

## Alíquotas internas cadastradas (dezembro/2026)

| UF | % | UF | % | UF | % |
|---|---|---|---|---|---|
| AC | 19 | MA | 23 | RJ | 20 + 2 FCP |
| AL | 20,5 | MG | 18 | RN | 20 |
| AM | 20 | MS | 17 | RO | 19,5 |
| AP | 18 | MT | 17 | RR | 20 |
| BA | 20,5 | PA | 19 | RS | 17 |
| CE | 20 | PB | 20 | SC | 17 |
| DF | 20 | PE | 20,5 | SE | 19 |
| ES | 17 | PI | 22,5 | SP | 18 |
| GO | 19 | PR | 19,5 | TO | 20 |

Quando um estado mudar a alíquota, clique em **Tabela de estados**, altere o número e salve.
A **MVA** depende do produto (NCM) e do estado, por isso o programa não vem com ela preenchida.
A MVA que você digita fica guardada para aquele estado de destino.

> **Importante:** confirme com o contador se o seu produto tem substituição tributária no estado do cliente e qual é a MVA certa.

As escolhas e a tabela ficam salvas em `%APPDATA%\CalculadoraICMSST`.

## Para programadores: como gerar o .exe

O código está em `src/` (C# / Windows Forms, .NET Framework 4.x). No Linux:

```bash
sudo apt-get install mono-mcs mono-devel
./build.sh        # roda os testes do cálculo e gera dist/CalculadoraICMSST.exe
```
