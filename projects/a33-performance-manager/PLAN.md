# Plano de voo — A33 Performance Manager

**Última atualização:** 16/12/2026  
**Estado:** Fase 0 concluída; Fase 1 em implementação.  
**Branch:** `project/a33-performance-manager`  
**Repositório de trabalho:** https://github.com/ddfilho2-art/ga36control/tree/project/a33-performance-manager  
**Plano completo:** Biblioteca do ChatGPT, `PLANO_A33_PERFORMANCE_MANAGER.md`.

## Diário de bordo

### 16/12/2026 — Abertura e pesquisa inicial
- Confirmado escopo: aplicativo A33 nativo, primeiro MVP somente leitura; meta de longo prazo investigar overclock além de 1.200 MHz, sem pressupor que 1.500 MHz seja viável.
- Pesquisa: datasheet A33 confirma Cortex-A7 quad-core e DVFS, mas não dá frequência máxima operacional em MHz. VDD-CPU recomendado de 0,9–1,4 V; 1,5 V é absolute maximum e não deve ser tratado como alvo.
- Manual A33: PLL_CPUX com faixa de saída de 200 MHz–2,6 GHz; limite do bloco PLL não comprova capacidade operacional da CPU/placa.
- Linux upstream A33: tabela OPP consultada termina em 1.008 GHz. DT comunitário antigo contém OPP 1.200 MHz associado a 1,32 V; não valida GA36-MB.
- CPUFSB é ferramenta Windows/FSB de placas PC; somente sua abordagem de UX servirá de referência. Implementação A33 usará CPUFreq/OPP.
- Branch isolada criada no repositório ga36control; main permanece intacta.
- Limitação da integração: não há ação de criar repositório GitHub novo. O projeto será mantido em diretório e pacote independentes nesta branch; migração para repo próprio poderá ocorrer depois.

### Próxima movimentação
1. Finalizar pacote Buildroot, aplicação de diagnóstico, script read-only e workflow CI.
2. Validar compilação ARMv7 e artefato HOME.
3. Só então solicitar coleta no microSD experimental de 256 GB.
