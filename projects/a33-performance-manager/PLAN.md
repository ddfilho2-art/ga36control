# Plano de voo — A33 Performance Manager

**Última atualização:** 16/12/2026  
**Estado:** scaffold publicado; primeira compilação CI em andamento.  
**Branch:** `project/a33-performance-manager`  
**Repositório de trabalho:** https://github.com/ddfilho2-art/ga36control/tree/project/a33-performance-manager  
**Plano completo:** Biblioteca do ChatGPT, `PLANO_A33_PERFORMANCE_MANAGER.md`.

## Diário de bordo

### 16/12/2026 — Abertura e pesquisa inicial
- Confirmado escopo: aplicativo A33 nativo, primeiro MVP somente leitura; meta de longo prazo investigar overclock além de 1.200 MHz, sem pressupor que 1.500 MHz seja viável.
- Pesquisa: datasheet A33 confirma Cortex-A7 quad-core e DVFS, mas não dá frequência máxima operacional em MHz. VDD-CPU recomendado de 0,9–1,4 V; 1,5 V é absolute maximum e não deve ser tratado como alvo.
- Manual A33: PLL_CPUX com faixa de saída de 200 MHz–2,6 GHz; limite do bloco PLL não comprova capacidade operacional da CPU/placa.
- Linux upstream A33: tabela OPP consultada termina em 1.008 GHz. DT comunitário antigo contém OPP 1.200 MHz associado a 1,32 V; não valida GA36-MB.
- Nova evidência no SDK Allwinner A33 (`a33_lichee_tools`, `sys_config.fex`): `max_freq` normal 1.200 MHz; `extremity_freq` 1.344 MHz para benchmark/demo com radiador a 1,46 V; nível superior de 1.536 MHz a 1,50 V. Como o datasheet recomenda até 1,4 V e 1,5 V é limite absoluto, nenhum desses pontos será habilitado como perfil operacional do A33PM.
- CPUFSB é ferramenta Windows/FSB de placas PC; somente sua abordagem de UX servirá de referência. Implementação A33 usará CPUFreq/OPP.
- Branch isolada criada no repositório ga36control; main permanece intacta.
- Limitação da integração: não há ação de criar repositório GitHub novo. O projeto será mantido em diretório e pacote independentes nesta branch; migração para repo próprio poderá ocorrer depois.

### Atualização — scaffold e workflow CI
- Criados README, plano espelhado, pesquisa técnica, pacote Buildroot independente, painel C++/SDL2/ImGui somente leitura, lançador Puppy e script de coleta read-only.
- Criado workflow `.github/workflows/build-a33-performance-manager.yml`, com compilação ARMv7, inspeção ELF, overlay HOME, proveniência e SHA-256.
- Run #1: https://github.com/ddfilho2-art/ga36control/actions/runs/49934818870 — checkout do projeto, checkout GoodLuckOS upstream e registro do pacote concluídos; construção do contêiner Buildroot em execução na última consulta. Build ainda não aprovado.
- `main` não foi alterada. A branch dedicada permanece o ambiente isolado.

### Atualização da pesquisa — SDK Allwinner
- Identificada a tabela DVFS do SDK Allwinner A33 `a33_lichee_tools/pack/chips/sun8iw5p1/configs/y3/sys_config.fex`: 1.200 MHz normal; 1.344 MHz como `extremity_freq` para benchmark/demo com radiador a 1,46 V; 1.536 MHz a 1,50 V.
- Interpretação registrada: precedente de BSP, não qualificação da GA36-MB. 1,46 V excede a faixa recomendada e 1,50 V coincide com o limite absoluto do datasheet; os valores ficam fora do escopo de controle da aplicação.

### Próxima movimentação
1. Acompanhar run #1 e corrigir os erros identificados nos logs.
2. Confirmar binário ARMv7, dependências e pacote HOME.
3. Só então solicitar coleta no microSD experimental de 256 GB.
