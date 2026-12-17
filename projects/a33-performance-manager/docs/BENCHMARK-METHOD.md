# Método do benchmark glmark2

## Objetivo

Obter uma baseline sintética e repetível da renderização OpenGL ES 2.0 do GA36-MB A33, antes de qualquer modificação experimental no Mesa, kernel ou DVFS.

## Execução

A interface A33PM encerra antes da execução para isolar a carga e evitar que sua própria interface altere a medição. O benchmark usa EGL surfaceless: não seleciona modos de vídeo nem assume que o driver Lima controla a tela. O script usa:
- Executável: `glmark2-es2-null` (EGL surfaceless / GLESv2 / off-screen).
- Resolução solicitada: `640x480`.
- Apresentação: `--off-screen` com FBO; não usa conector DRM/KMS nem swap de display.
- Rodadas: três processos completos independentes, com intervalo curto.
- Validação: o processo precisa terminar com código zero, produzir linha Score numérica e identificar `Lima` ou `Mali-4xx` em `GL_RENDERER`. Qualquer renderer software ou diferente é rejeitado; a execução incompleta não pode criar baseline.

A média, mediana, menor e maior pontuação são gravadas. Uma execução com menos de três resultados válidos é marcada como incompleta e não cria nem substitui a baseline.

## Baseline e comparação

A primeira execução com 3/3 resultados válidos cria `benchmarks/glmark2-baseline-<chave>.txt`. A chave combina versão do Mesa, versão do glmark2, commit upstream do glmark2, versão do kernel e commit GoodLuckOS registrados no payload. Cada execução posterior da mesma combinação é comparada à média daquela baseline e registra variação percentual. Um novo stack cria uma baseline separada, evitando comparar builds diferentes.

Recrie a baseline somente depois de uma mudança deliberada do stack gráfico (por exemplo, nova compilação Mesa/kernel). Não compare pontuações de builds diferentes como se fossem um ajuste único de clock. O aplicativo ainda não oferece botão de apagar baseline; para reiniciar a referência de um stack, remova o arquivo `glmark2-baseline-<chave>.txt` correspondente na pasta de benchmarks.

## Arquivos

Pasta:
`$HOME/.local/share/a33-performance-manager/benchmarks/`

Cada execução gera:
- Um resumo `glmark2-*-summary.txt`.
- Três logs individuais `glmark2-*-run1.log`, `run2.log`, `run3.log` (quando cada processo for iniciado).
- Baseline da primeira execução completa de cada stack `glmark2-baseline-<chave>.txt`.

O relatório técnico do A33PM inclui o caminho do último resumo.

## Como interpretar

O glmark2 oferece cenas padronizadas que exercitam diferentes partes do caminho OpenGL ES 2.0. A pontuação não é uma nota universal de GPU e não reproduz todos os jogos, codecs ou cargas do sistema. Use os logs para conferir renderer, versão OpenGL ES, cenas e erros. A pontuação só é comparável quando resolução, backend surfaceless, versão do benchmark, Mesa, kernel, driver, estado térmico, governor e demais condições relevantes são equivalentes.

Documentação do projeto: https://github.com/glmark2/glmark2
Opções da linha de comando: https://github.com/glmark2/glmark2/blob/master/src/options.cpp
O GoodLuckOS utiliza Buildroot 2026.08-rc2. O CI fixa a fonte upstream glmark2 no commit `22c527cb0556f3a1ac4445aaa52cc532760928d5`, que inclui o flavor `null-glesv2`; a resolução da extensão `EGL_MESA_platform_surfaceless` e o renderer Lima só podem ser confirmados no teste físico.

## Limites

O script não altera frequências, governors, tensões, OPP, Device Tree ou kernel. Não faz overclock. O benchmark off-screen precisa que Mesa EGL e o driver Lima encontrem o render node do Mali. O script força `EGL_PLATFORM=surfaceless` e `MESA_LOADER_DRIVER_OVERRIDE=lima`, e exige confirmação de `GL_RENDERER` antes de aceitar a pontuação. A interface A33PM é reiniciada após o teste.
