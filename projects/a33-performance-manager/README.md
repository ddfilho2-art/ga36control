# A33 Performance Manager (A33PM)

Aplicativo nativo de monitoramento, benchmark e diagnóstico da GPU/CPU Allwinner A33 no GA36-MB / clone R36S.

## Estado e escopo da versão

Esta versão amplia o MVP inicial com:
- Monitoramento de CPUFreq, temperatura e sensores térmicos.
- Monitoramento somente de leitura dos dispositivos expostos em `/sys/class/devfreq`, incluindo frequências, limites, governadores e estatísticas.
- Relatório técnico integrado, incluindo CPUFreq, devfreq, DRM, reguladores, Device Tree, kernel e relógio do sistema.
- Benchmark OpenGL ES 2.0 usando `glmark2-es2-null` com EGL surfaceless e FBO off-screen de 640×480. São três rodadas independentes; notas só são aceitas se o `GL_RENDERER` identificar Lima/Mali-4xx.
- Criação automática de baseline na primeira execução com três resultados válidos, média, mediana, menor/maior valor e comparação percentual em execuções subsequentes.
- Captura pontual de diagnósticos do compilador Mesa Lima GP/PP e shader-db, sem ativar flags no uso normal.

**Ainda não há controle de clock ou tensão.** O aplicativo não escreve em sysfs, não altera governor, OPP, Device Tree, kernel, PLL ou registradores. A frequência GPU só poderá ser controlada quando houver uma tabela OPP validada e associação confiável de alimentação; o controle de CPU acima dos valores anunciados pelo kernel também permanece bloqueado.

## Hardware de referência

- Allwinner A33, quad-core Cortex-A7 / ARMv7.
- Placa GA36-MB V1.2-20260416, Device Tree reportado como `GA36-MB A33`.
- GoodLuckOS / Puppy Linux.
- CPUFreq observado no equipamento: 120 MHz–1.200 MHz.
- Frequência máxima de 1.200 MHz reportada pelo kernel não é prova de capacidade de overclock acima desse limite.
- Usar exclusivamente o microSD experimental de 256 GB para testes. Preservar o cartão Panel 1 funcional.

## Abas do aplicativo

- **Resumo:** leituras resumidas de CPU, frequência, governador e temperatura.
- **CPU / CPUFreq:** identificação, uso agregado, driver, frequência e limites.
- **GPU:** dispositivos devfreq expostos, governador, clocks, limites, frequências e estatísticas.
- **Benchmark:** três execuções glmark2, baseline e histórico.
- **Shaders:** captura diagnóstica de GP/PP/shader-db.
- **Térmica:** sensores disponibilizados pelo kernel.
- **Relatório:** geração local de relatório técnico somente leitura.
- **Sistema:** kernel, distribuição, Device Tree e linha de comando.

## Benchmark

O executável null/surfaceless e o runtime Mesa/Lima usados pelo benchmark são empacotados em uma subpasta isolada `glmark/`; isso evita substituir as bibliotecas SDL2/ImGui da interface A33PM. O backend surfaceless evita depender do controlador de display `sun4i-drm`, pois o Lima é o motor de renderização separado. A fonte glmark2 fica fixada no commit `22c527cb0556f3a1ac4445aaa52cc532760928d5`, que contém o flavor null/surfaceless.
Ao iniciar o benchmark, a interface fecha temporariamente para isolar a carga; o script executa três rodadas off-screen e abre o A33PM novamente. Consulte [método do benchmark](docs/BENCHMARK-METHOD.md).

A nota do glmark2 é uma medida sintética do conjunto de cenas OpenGL ES 2.0. Não é equivalente ao AnTuTu, a um jogo específico ou a um FPS universal. Compare somente resultados feitos com a mesma resolução, build do Mesa/glmark2, kernel, perfil térmico e estado do sistema. O sistema cria uma baseline separada para cada combinação de versões e só registra referência com 3/3 execuções válidas.

## Laboratório de shaders

A aba Shaders executa uma captura com `LIMA_DEBUG=gp,pp,shaderdb` em um processo isolado usando EGL surfaceless. Os logs ajudam a inspecionar compilação GP/PP e shaders; não representam por si só uma otimização nem uma medição de desempenho. O projeto ainda não modifica o código-fonte do Mesa: qualquer patch GPIR/PPIR deve ser motivado pelos logs e validado visualmente e por benchmark. Consulte [guia do laboratório](docs/SHADER-LAB.md).

## Regras de segurança

1. Não escrever diretamente em PLL/CCU, MMIO ou `/dev/mem`.
2. Não ajustar tensão em runtime.
3. Não criar OPP arbitrário na interface.
4. Não ativar overclock experimental sem caracterização elétrica, térmica e de estabilidade.
5. Não usar valores de demonstração do SDK Allwinner como perfil operacional para a GA36-MB.
6. Não alterar o cartão Panel 1.
7. Não declarar estabilidade com base em uma única execução de benchmark.
8. Não comparar baseline quando build do Mesa/kernel, resolução ou condições do teste forem diferentes.

## Arquitetura e compilação

- Aplicativo: C++11 + SDL2 + Dear ImGui.
- Build: Buildroot do GoodLuckOS; pacote A33PM registrado temporariamente e isoladamente durante CI.
- Benchmark: glmark2 `null-glesv2` com EGL surfaceless; runtime Mesa/Lima isolado no overlay HOME.
- Instalação: mesclar a pasta `.local` do artefato na partição HOME, sem substituir a pasta inteira.
- Repositório/branch: [ga36control — project/a33-performance-manager](https://github.com/ddfilho2-art/ga36control/tree/project/a33-performance-manager).

## Backend gráfico e critério de validade

O Lima renderiza, mas não controla a saída física da tela; no Allwinner, o display é um driver separado (`sun4i-drm`). Por isso, a pontuação de referência usa o backend surfaceless e rejeita qualquer execução cujo `GL_RENDERER` não confirme Lima/Mali-4xx. A documentação do driver Lima descreve essa separação: https://docs.mesa3d.org/drivers/lima.html.

O Buildroot usado pelo GoodLuckOS traz o pacote glmark2 2023.01, anterior ao backend null/surfaceless. O CI usa uma cópia upstream fixada por commit, registrada no arquivo `glmark/BUILD-INFO.txt`, sem modificar a versão instalada do GoodLuckOS.

## Documentação

- [Plano de voo e diário de bordo](PLAN.md)
- [Método do benchmark](docs/BENCHMARK-METHOD.md)
- [Laboratório GP/PP](docs/SHADER-LAB.md)
- [Prontidão DVFS da GPU](docs/GPU-DVFS-READINESS.md)
- [Pesquisa técnica](docs/RESEARCH.md)
