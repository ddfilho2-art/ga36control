# A33 Performance Manager (A33PM)

Aplicativo nativo para monitoramento e, em fases posteriores, gerenciamento controlado de desempenho da CPU Allwinner A33 no GA36-MB / R36S clone.

## Estado atual

**Fase 1 — MVP de diagnóstico somente leitura.** A primeira versão não altera frequência, tensão, governador, kernel, Device Tree, módulos ou registradores.

## Hardware de referência

- Allwinner A33, quad-core ARM Cortex-A7 / ARMv7.
- Placa GA36-MB V1.2-20260416, variante Gecko.
- GoodLuckOS / Puppy Linux.
- Frequência previamente observada: 1.200 MHz.
- Panel 1 funcional deve permanecer intacto. Testes físicos futuros serão feitos somente no microSD experimental de 256 GB.

## Inspiração CPUFSB

CPUFSB é uma ferramenta antiga de Windows para FSB/PLL de placas-mãe de PC. Seu conceito de interface (monitoramento, seleção de perfis e status) é uma referência visual, mas seu mecanismo não é aplicável ao A33. O A33PM usa as interfaces Linux CPUFreq/OPP.

## Arquitetura

- Aplicativo: C++11 + SDL2 + Dear ImGui.
- Build: Buildroot do GoodLuckOS, com pacote A33PM independente.
- Instalação: overlay na partição HOME, sem substituir diretórios existentes.
- Diagnóstico: leitura de `/proc` e `/sys`.
- Controle futuro: apenas atributos CPUFreq documentados e valores efetivamente anunciados pelo kernel, com validação e rollback.
- OPPs acima de 1.200 MHz: investigação isolada de kernel/Device Tree, condicionada a dados elétricos e térmicos reais.

## Regras inegociáveis

1. Não escrever diretamente em PLL/CCU, MMIO ou `/dev/mem`.
2. Não ajustar tensão em runtime.
3. Não criar OPP arbitrário na interface gráfica.
4. Não ativar experimentalmente frequências sem conhecer regulador, faixa de tensão, sensores térmicos e limites do kernel.
5. Não alterar o microSD Panel 1 funcional.
6. Não declarar estabilidade com base em uma execução isolada de benchmark.

## Documentação

- [Plano de voo e diário de bordo](PLAN.md)
- [Pesquisa técnica e referências](docs/RESEARCH.md)

O plano completo também é mantido na Biblioteca do ChatGPT como `PLANO_A33_PERFORMANCE_MANAGER.md`.
