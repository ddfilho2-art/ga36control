# Método do benchmark glmark2

## Objetivo

Obter uma baseline sintética e repetível da renderização OpenGL ES 2.0 do GA36-MB A33, antes de qualquer modificação experimental no Mesa, kernel ou DVFS.

## Execução

A interface A33PM encerra antes da execução, liberando a sessão DRM/KMS. O script usa:
- Executável: `glmark2-es2-drm` (backend DRM / GLESv2 / GBM).
- Resolução solicitada: `640x480`.
- Swap: `immediate`, disponível no flavor DRM.
- Rodadas: três processos completos independentes, com intervalo curto.
- Validação: o processo precisa terminar com código zero e produzir linha Score numérica.

A média, mediana, menor e maior pontuação são gravadas. Uma execução com menos de três resultados válidos é marcada como incompleta e não cria nem substitui a baseline.

## Baseline e comparação

A primeira execução com 3/3 resultados válidos cria `benchmarks/glmark2-baseline-<chave>.txt`. A chave combina versão do Mesa, versão do glmark2, versão do kernel e commit GoodLuckOS registrados no payload. Cada execução posterior da mesma combinação é comparada à média daquela baseline e registra variação percentual. Um novo stack cria uma baseline separada, evitando comparar builds diferentes.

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

O glmark2 oferece cenas padronizadas que exercitam diferentes partes do caminho OpenGL ES 2.0. A pontuação não é uma nota universal de GPU e não reproduz todos os jogos, codecs ou cargas do sistema. Use os logs para conferir renderer, versão OpenGL ES, cenas e erros. A pontuação só é comparável quando resolução, swap mode, versão do benchmark, Mesa, kernel, driver, estado térmico, governor e demais condições relevantes são equivalentes.

Documentação do projeto: https://github.com/glmark2/glmark2
Opções da linha de comando: https://github.com/glmark2/glmark2/blob/master/src/options.cpp
Buildroot 2026.08.1 seleciona o flavor DRM/GLESv2 quando EGL, GBM, GLES, UDEV e threads estão disponíveis: https://fossies.org/linux/buildroot/package/glmark2/Config.in

## Limites

O script não altera frequências, governors, tensões, OPP, Device Tree ou kernel. Não faz overclock. O benchmark DRM deve ser executado sem outro cliente ativo usando o DRM/KMS principal; por isso o A33PM fecha e reinicia automaticamente.
