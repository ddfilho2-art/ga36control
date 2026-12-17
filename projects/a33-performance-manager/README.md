# A33 Performance Manager (A33PM)

Aplicativo nativo de monitoramento, benchmark e diagnóstico da GPU/CPU Allwinner A33 no GA36-MB / clone R36S.

## Estado e escopo da versão

Esta versão amplia o MVP inicial com:
- Monitoramento de CPUFreq, temperatura e sensores térmicos.
- Monitoramento somente de leitura dos dispositivos expostos em `/sys/class/devfreq`, incluindo frequências, limites, governadores e estatísticas.
- Relatório técnico integrado, incluindo CPUFreq, devfreq, DRM, reguladores, Device Tree, kernel e relógio do sistema.
- Benchmark OpenGL ES 2.0 usando `glmark2-es2-drm`, em três rodadas com resolução solicitada de 640×480 e swap imediato.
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

O executável DRM/GLES2 e o runtime Mesa/Lima usados pelo benchmark são empacotados em uma subpasta isolada `glmark/`; isso evita substituir as bibliotecas SDL2/ImGui da interface A33PM.
Ao iniciar o benchmark, a interface fecha temporariamente para liberar DRM/KMS; o script executa três rodadas e abre o A33PM novamente. Consulte [método do benchmark](docs/BENCHMARK-METHOD.md).

A nota do glmark2 é uma medida sintética do conjunto de cenas OpenGL ES 2.0. Não é equivalente ao AnTuTu, a um jogo específico ou a um FPS universal. Compare somente resultados feitos com a mesma resolução, modo de swap, build do Mesa, kernel, perfil térmico e estado do sistema.

## Laboratório de shaders

A aba Shaders executa uma captura com `LIMA_DEBUG=gp,pp,shaderdb` em um processo isolado. Os logs ajudam a inspecionar compilação GP/PP e shaders; não representam por si só uma otimização nem uma medição de desempenho. O projeto ainda não modifica o código-fonte do Mesa: qualquer patch GPIR/PPIR deve ser motivado pelos logs e validado visualmente e por benchmark. Consulte [guia do laboratório](docs/SHADER-LAB.md).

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
- Benchmark: Buildroot glmark2 DRM/GLESv2; runtime Mesa/Lima isolado no overlay HOME.
- Instalação: mesclar a pasta `.local` do artefato na partição HOME, sem substituir a pasta inteira.
- Repositório/branch: [ga36control — project/a33-performance-manager](https://github.com/ddfilho2-art/ga36control/tree/project/a33-performance-manager).

## Documentação

- [Plano de voo e diário de bordo](PLAN.md)
- [Método do benchmark](docs/BENCHMARK-METHOD.md)
- [Laboratório GP/PP](docs/SHADER-LAB.md)
- [Prontidão DVFS da GPU](docs/GPU-DVFS-READINESS.md)
- [Pesquisa técnica](docs/RESEARCH.md)
