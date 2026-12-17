# Laboratório do compilador Mesa Lima (GP/PP)

## Objetivo

Coletar informações do compilador de shaders do driver Mesa Lima para orientar futuras investigações de desempenho e correções de renderização.

## Captura atual

A ação da aba Shaders:
1. Fecha o A33PM para isolar a carga da GPU; a captura off-screen não depende do controlador de display.
2. Inicia uma execução do glmark2 null/GLES2 com EGL surfaceless e `LIMA_DEBUG=gp,pp,shaderdb`.
3. Grava a saída completa em `$HOME/.local/share/a33-performance-manager/shader-diagnostics/`.
4. Reabre o A33PM e apresenta o caminho do log.

A captura é diagnóstica: as flags podem aumentar bastante o log e o tempo da execução. Não use sua duração como benchmark e não compare a pontuação dessa execução à baseline normal.

## Flags documentadas

A documentação do Mesa Lima descreve:
- `gp`: resultado do compilador de shaders do Geometry Processor.
- `pp`: resultado do compilador de shaders do Pixel Processor.
- `shaderdb`: informações de shader para shader-db.
- `diskcache`: informações do cache de shaders.
- `dump`: grava o fluxo de comandos da GPU em `$PWD/lima.dump`.

`LIMA_PPIR_FORCE_SPILLING` força spilling de variáveis no PPIR e é explicitamente uma opção de desenvolvimento. Não é ativada pelo A33PM e não será tratada como perfil de desempenho padrão.

Referência oficial: https://docs.mesa3d.org/drivers/lima.html

## GPIR / PPIR

O log permite investigar o caminho GP e PP, incluindo geração e spilling de shaders. Ainda não há patch de otimização aplicado ao código do Mesa. Não é tecnicamente correto escolher uma otimização ou afirmar que PPIR é o gargalo principal sem analisar shaders reais e o log do hardware.

## Processo para futuras correções

1. Preservar um log original e o benchmark baseline da mesma build.
2. Selecionar um caso ou shader que apresente custo ou erro identificado.
3. Alterar uma única hipótese no código Mesa em branch própria.
4. Recompilar Mesa e gerar novo overlay/artefato de teste isolado.
5. Executar validação gráfica e conferir artefatos de cor, geometria e textura.
6. Executar três benchmarks idênticos e comparar mediana/média.
7. Manter ou reverter a alteração conforme resultado reproduzível.

Não alterar o driver instalado em uso diário nem modificar o cartão Panel 1.
