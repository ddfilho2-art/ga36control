# Plano de voo — A33 Performance Manager

**Última atualização:** 18/12/2026
**Estado:** compilação ARMv7 concluída nos runs #61/#62; empacotamento do runtime Mesa/glmark2 em revisão. Run #63 em andamento com resolução recursiva de dependências reforçada. Nenhuma instalação autorizada ainda.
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

### Atualização da pesquisa — PMIC GA36-MB (pista, não confirmação)
- Autópsia independente do GA36-MB V1.1 identifica PMIC AXP22x; a revisão do usuário é V1.2, portanto o componente não foi assumido. A identificação deve ser tentada por sysfs/procfs e metadados de dispositivos, sem abrir o console.
- Referências adicionadas ao RESEARCH.md: madeiragab/darkos-ga36-port README e hardware autopsy.

### Atualização da pesquisa — SDK Allwinner
- Identificada a tabela DVFS do SDK Allwinner A33 `a33_lichee_tools/pack/chips/sun8iw5p1/configs/y3/sys_config.fex`: 1.200 MHz normal; 1.344 MHz como `extremity_freq` para benchmark/demo com radiador a 1,46 V; 1.536 MHz a 1,50 V.
- Interpretação registrada: precedente de BSP, não qualificação da GA36-MB. 1,46 V excede a faixa recomendada e 1,50 V coincide com o limite absoluto do datasheet; os valores ficam fora do escopo de controle da aplicação.

### Próxima movimentação
1. Acompanhar run #1 e corrigir os erros identificados nos logs.
2. Confirmar binário ARMv7, dependências e pacote HOME.
3. Só então solicitar coleta no microSD experimental de 256 GB.


### 17/12/2026 — Primeira compilação concluída e revisão de runtime
- Run #1 concluído com sucesso: https://github.com/ddfilho2-art/ga36control/actions/runs/49934818870
- Buildroot compilou o aplicativo para ARM hard-float; ELF confirmado como 32-bit ARM EABI5, PIE, dinâmico, interpretador `/lib/ld-linux-armhf.so.3`.
- Artefato HOME criado e baixado para inspeção; conteúdo interno confirmado: binário, libimgui, lançador, coletor read-only e entrada de menu.
- SHA-256 do ZIP interno: `90f5052278f1b90e0705aa11f9044b78cbb3662639553a5fbb00477b32f97c6b`.
- Revisão detectou dependência dinâmica `libSDL2-2.0.so.0` que não estava incluída no overlay (embora usada no build). Para não pressupor que a imagem HOME instalada tenha a mesma biblioteca, o workflow foi corrigido para incluir SDL2 junto do ImGui. Esta correção foi commitada como `3636cc4` e disparou nova compilação.
- **Não instalar ainda** o primeiro artefato: será substituído por pacote que inclui runtime SDL2.
- Segunda execução CI, acionada pelo commit `3636cc4`: run #2 `49946312677`, em andamento na montagem do contêiner Buildroot na última consulta. https://github.com/ddfilho2-art/ga36control/actions/runs/49946312677
- Limitação de validação: compilação/inspeção ELF confirmam arquitetura e dependências declaradas, mas ainda não substituem teste real de abertura no console.
- A cópia do plano na Biblioteca não pôde ser sobrescrita nesta sessão porque o serviço de arquivos informou limite temporário de uploads (nova tentativa após 23 horas). O plano no GitHub foi atualizado normalmente; manter a sincronização da Biblioteca como pendência.

### Próxima movimentação
1. Acompanhar a segunda execução CI e confirmar que SDL2 foi empacotada.
2. Baixar/inspecionar o overlay corrigido e validar hashes.
3. Só então orientar instalação no microSD experimental de 256 GB e coleta do relatório CPUFreq/thermal/regulator/Device Tree.


### 17/12/2026 — Build #2 aprovado e pacote validado estaticamente
- Run #2 concluído com sucesso: https://github.com/ddfilho2-art/ga36control/actions/runs/49946312677
- Commit do projeto: `3636cc4c0fb46a23f4e8a93f29369d0fd211343f`; commit GoodLuckOS usado no build: `4598a3f911a5db88f2579b317db30e7d1064ebec`.
- Artefato GitHub Actions `A33-Performance-Manager-HOME`, ID `17070352710`, tamanho 1.675.056 bytes, validade até 16/01/2027.
- SHA-256 do ZIP externo: `4d37e9ab0b2f8225f62a9e224961e4d14d9a300c0ef33f52561bbe8d6df447a6`. SHA-256 do ZIP HOME interno: `ec26bca1af860405877645da0ff64ea64d395c8d18495c6864353f9d167f3bde`.
- Inspeção do conteúdo confirmou executável ARM ELF32 EABI5 hard-float/PIE; SDL2 (versão 2.32.10) e libimgui incluídas no overlay, além do lançador, menu Puppy, coletor read-only e LEIA-ME.
- Dependências dinâmicas da SDL2 empacotada: libc, libm e loader ARM. O lançador inclui o diretório local de bibliotecas em LD_LIBRARY_PATH; libimgui depende da SDL2 local.
- Revisão do coletor confirmou leitura de /proc e /sys, incluindo CPUFreq, thermal, regulators e Device Tree; não contém escrita nessas interfaces nem mudanças de boot.
- **Build #2 aprovado para teste inicial de instalação/abertura/diagnóstico**, não para overclock. A execução real no GA36 ainda é necessária para validar interface gráfica e disponibilidade de bibliotecas/carregamento SDL no ambiente.
- Instrução de segurança mantida: usar exclusivamente o microSD experimental de 256 GB; preservar o cartão Panel 1 funcional. Mesclar a pasta `.local` na HOME, sem apagar/substituir a pasta inteira.
- O artefato #1 permanece reprovado para instalação por ausência de SDL2.
- Cópia local completa do plano deve ser sincronizada com a Biblioteca quando o limite temporário de upload permitir.

### Próxima movimentação
1. Preparar instrução simples de instalação do overlay #2 no cartão experimental, mantendo backup da pasta `.local`.
2. Após boot, abrir System > A33 Performance Manager e verificar se a janela aparece sem erro.
3. Executar `collect-a33-oc-report.sh` e obter o relatório para identificar CPUFreq/OPP, thermal, reguladores, PMIC e Device Tree expostos.
4. Só após análise do relatório, definir o próximo passo de diagnóstico; nenhuma alteração de frequência/tensão nesta fase.


### 17/12/2026 — Instalador Windows para o primeiro teste do Build #2
- Criado o kit local `A33PM_Instalador_Windows_Build2.zip` com instalador de duplo clique: `INSTALAR_A33PM.bat` → PowerShell → Ubuntu/WSL.
- O script verifica o payload por SHA-256, procura automaticamente uma única partição `vfat` em disco de pelo menos 200 GB (cartão de 256 GB), tenta montá-la em `/mnt/ga36-home` e confirma dispositivo/partição antes de instalar.
- Exige confirmação digitada `INSTALAR`; preserva a pasta `.local` e faz backup somente dos destinos A33PM que já existirem em `HOME/.a33pm-backup/<data-hora>/`.
- Depois da cópia, confere hashes dos arquivos, grava `A33PM-INSTALACAO-RESULTADO.txt` e não escreve na partição Linux/boot nem altera kernel, DTB, CPUFreq, governor ou tensão.
- Verificações: `bash -n` passou; os sete arquivos do payload passaram no SHA-256; execução sem cartão anexado encerrou com segurança (código 2, nenhuma cópia).
- ZIP do instalador SHA-256: `80e6203522dcb0251b5149c4f30afc745d7594e1e5f9bac2e50248b4ae1f6f37`.
- Limitação: ainda não testado com o microSD físico montado. O cartão precisa estar anexado ao Ubuntu/WSL via usbipd. O teste real da instalação e da interface no console continua pendente.


### 17/12/2026 — Relatorio tecnico integrado a interface (correcao solicitada no teste fisico)
- O primeiro teste fisico confirmou que o A33 Performance Manager abre no GA36, mas o procedimento externo do coletor por terminal falhou por divergencia de caminho/nome de usuario.
- Decisao: eliminar a dependencia do terminal para a coleta principal. Adicionada a aba **Relatorio** no proprio aplicativo, com botao **GERAR RELATORIO TECNICO**.
- O relatorio e gravado automaticamente em `$HOME/a33-oc-report-AAAAMMDD-HHMMSS.txt`; se HOME nao estiver gravavel, usa `/tmp`. O caminho final e exibido na tela.
- Coleta somente de leitura: cpuinfo, cmdline, meminfo, CPUFreq/policies, sensores termicos, reguladores, Device Tree e metadados DRM/GPU disponiveis.
- Alteracao de codigo commitada em `7469f784b068c4c63ee36fb9077224de5c76533d`; instrucoes do pacote atualizadas em `229714fa0fcb2832d5db574bf39daf0e71cfec5e`.
- **Pendente:** executar Build #3, revisar logs/artefato, instalar a nova versao por cima da atual no microSD experimental e validar o botao/arquivo no console. Build #2 continua instalado e funcional; nao e necessario desinstala-lo.
- Nenhum controle de frequencia/tensao foi adicionado. Nenhuma escrita em sysfs, Device Tree, boot ou kernel.

### 17/12/2026 — Monitoramento GPU Lima/devfreq (somente leitura)
- Revisados os dois builds acionados pela inclusão do relatório integrado: runs #3 (ID `50094655940`) e #4 (ID `50094677326`) concluíram com sucesso; ambos produziram artefatos HOME. O build #3 corresponde ao código do relatório integrado; o #4 recompilou após a atualização das instruções do pacote.
- O relatório físico do GA36-MB confirmou `GA36-MB A33`, quatro Cortex-A7, CPUFreq `cpufreq-dt` de 120 a 1.200 MHz, sensor `cpu-thermal` a 50,22 °C no instante da coleta e regulador `vdd-cpu` reportando 1,32 V.
- A mensagem Lima `_opp_set_regulators: no regulator (mali) found` foi reclassificada como pista, não prova de GPU sem alimentação ou ausência de devfreq. É necessário verificar diretamente `/sys/class/devfreq`, associação do dispositivo e interfaces DRM.
- Commit `f45b5c934cb28362c15cd95f51f39c96bee346bb`: adicionada aba GPU ao A33PM, com leitura de dispositivos devfreq, governador, frequência atual, limites, frequências e governadores disponíveis, estatísticas de transição e identificação DRM disponível. Coleta atualizada para incluir devfreq e metadados GPU.
- Commit `221a202767d81ec2c83d3b74ced4e621f93fe6df`: coletor shell também passou a registrar GPU devfreq, DRM, disponibilidade de glmark2 e avisar quando o relógio do sistema está em 1970; nesse caso, usa uptime como identificador, sem fingir que é data civil.
- Commit `ba8b787b2b800a946a1491c92069515788c2b92d`: mesma proteção de relógio inválido aplicada ao gerador integrado do aplicativo. O relatório não usará mais data de 1970 como se fosse uma data real; registrará `clock-unset-uptime-*` e explicará a condição.
- Toda a instrumentação permanece somente de leitura. Não escreve em sysfs, não muda clocks, governors, tensão, OPP, Device Tree ou kernel.
- Run #6 (ID `50177003694`) foi disparado pelo commit do coletor; estava pendente/aguardando runner na última consulta. Aguardar conclusão e revisar logs/artefato antes de qualquer instalação.
- Benchmark glmark2 ainda não foi integrado: a presença de um pacote Buildroot upstream não comprova que o defconfig GoodLuckOS tenha EGL/GLES/GBM/DRM/udev compatíveis nem que a variante DRM GLES2 funcione no ambiente gráfico do Puppy. A integração será feita após validar dependências e modo de execução sem conflito com a interface SDL2.
- GPIR/PPIR continua em trilha de desenvolvimento Mesa separada; nenhuma flag de depuração será ativada automaticamente em uso normal.

### Próximas movimentações
1. Acompanhar run #5 e revisar o binário ARMv7, dependências e artefato HOME.
2. Confirmar no console se a aba GPU encontra dispositivos em `/sys/class/devfreq`; gerar novo relatório pelo botão integrado.
3. Com o resultado real, decidir se há OPP/devfreq ativo ou se o trabalho seguinte deve ser na configuração de kernel/Device Tree.
4. Investigar a viabilidade do glmark2-es2 no Buildroot GoodLuckOS sem assumir backend EGL/GBM.
5. Só depois desenvolver benchmark repetível com três execuções, média/mediana, condições registradas e histórico persistente.
- Inspeção do `goodluck_defconfig` upstream confirmou Mesa3D + Lima, EGL, GLES, SDL2 KMSDRM e eudev. O suporte GBM é selecionado como dependência de EGL no Buildroot consultado; isso torna o flavor `glmark2-es2-drm` plausível, mas a confirmação final depende da resolução Kconfig e da compilação no mesmo Buildroot usado pelo GoodLuckOS. O teste deve rodar fora da janela A33PM para evitar disputa pelo DRM/KMS.


### 17/12/2026 — Ampliação integrada: GPU, benchmark, shaders e diagnóstico elétrico
- Analisado o relatório físico fornecido pelo usuário: GA36-MB A33, quatro Cortex-A7, kernel 7.3.8-dirty, CPUFreq cpufreq-dt 120–1.200 MHz, governor schedutil (também disponível performance), temperatura CPU 50,22 °C no momento da coleta e vdd-cpu reportado por sysfs como 1,32 V.
- A mensagem Lima "_opp_set_regulators: no regulator (mali) found" foi mantida como pista, sem concluir que a GPU esteja sem alimentação ou que devfreq não exista. O relatório inicial não continha /sys/class/devfreq; a próxima coleta agora inclui seus dispositivos, governor, frequências, limites, estatísticas e campos opcionais de utilização/carga.
- A aba GPU do A33PM agora monitora todos os dispositivos devfreq expostos pelo kernel. Exibe frequência atual, limites, lista de frequências, governor, frequência alvo, intervalo de amostragem, tempos/carga se o driver fornecer esses atributos e estatísticas de transição. Tudo somente leitura.
- O relatório integrado e o coletor shell foram ampliados para incluir devfreq, DRM, clocks de debugfs e propriedades binárias do Device Tree relacionadas a GPU, OPP, reguladores, alimentação e clocks (operating-points-v2, opp-hz, opp-microvolt, mali-supply, gpu-supply, clocks, assigned-clock-rates, power-domains e outras). As propriedades são registradas em hexadecimal; nada é escrito no DTB.
- Correção de RTC: quando o horário civil estiver em 1969/1970, o relatório usa identificador baseado em /proc/uptime e informa que o relógio não está ajustado.
- Correção da escolha do benchmark: a documentação Mesa confirma que Lima é o renderer Mali-400 e não controla a saída de display; no Allwinner o display é separado (sun4i-drm) e a apresentação usa KMSRO. Evitado usar cegamente glmark2-es2-drm, que poderia medir ou selecionar a placa de display em vez do render node Lima.
- O benchmark foi redesenhado para glmark2-es2-null, EGL surfaceless com FBO off-screen 640×480 e sem conector/swap DRM. O CI obtém fonte glmark2 fixada no commit upstream 22c527cb0556f3a1ac4445aaa52cc532760928d5 (inclui o backend null/surfaceless), pois o pacote Buildroot GoodLuckOS usa glmark2 2023.01, anterior a esse backend.
- O script de benchmark fecha temporariamente o A33PM para isolar a carga, força EGL_PLATFORM=surfaceless e MESA_LOADER_DRIVER_OVERRIDE=lima, executa três rodadas e só aceita cada nota se: retorno do processo for zero, existir glmark2 Score numérico e GL_RENDERER identificar Lima/Mali-4xx. Renderer de software, outro driver, falha EGL ou rodada incompleta são rejeitados; não criam/atualizam baseline.
- A primeira execução válida (3/3) cria baseline automaticamente. Chave da baseline combina Mesa, glmark2, commit upstream glmark2, kernel e commit GoodLuckOS. Execuções posteriores do mesmo stack registram média, mediana, mínimo, máximo e variação percentual. Builds diferentes usam baselines separadas.
- O workflow de CI clona o GoodLuckOS, fixa e verifica fonte glmark2, injeta temporariamente o flavor null-glesv2 no pacote Buildroot, compila para ARMv7, empacota runtime Mesa/Lima e dependências ELF em pasta própria glmark/ (não substitui as bibliotecas SDL2/ImGui do A33PM), registra versões, commits e hashes e valida a sintaxe dos scripts antes da compilação longa.
- Aba Shaders criada: executa o glmark2 off-screen com LIMA_DEBUG=gp,pp,shaderdb, salva log completo e reabre a interface. Flags não ficam persistidas; LIMA_PPIR_FORCE_SPILLING não é habilitada. Log de diagnóstico não é considerado benchmark.
- Scripts têm trava de execução com PID, recuperação de lock obsoleto, limpeza e reabertura automática do app. O relatório inclui caminho do resumo do benchmark e do último log de shaders.
- Documentação criada/atualizada: README.md, docs/BENCHMARK-METHOD.md, docs/SHADER-LAB.md, docs/GPU-DVFS-READINESS.md.
- Commits principais desta ampliação: f45b5c9 (monitor GPU), 4e0392e (Device Tree scan), 787c7be (fonte glmark2 surfaceless e pacote), 5946b34 (benchmark off-screen e validação Lima), 64ab597/152f243 (diagnóstico GP/PP e locks), 6b8d943 (telemetria devfreq opcional), mais ajustes de documentação e robustez.
- Execução de CI mais recente: run #49, ID 50181486544, status pending; GitHub ainda não retornou jobs nem artefatos na última consulta. O run #48 foi sucedido pelas alterações posteriores de documentação. Artefatos antigos de builds #2–#4 não incluem todas estas mudanças e não devem ser instalados como pacote final.

### Situação e próximos passos
1. CI: acompanhar exclusivamente a execução final do workflow integrada (run #48 ou a execução sucessora do commit mais recente), corrigir falhas com base nos logs e validar binário ARM32, dependências SDL2/ImGui e runtime Mesa/Lima.
2. Pacote final: inspecionar conteúdo e SHA-256 do HOME overlay antes de orientar qualquer instalação.
3. Ação manual do usuário, somente depois do pacote aprovado: no microSD experimental de 256 GB, fazer backup da .local, mesclar o overlay .local sem apagar a pasta inteira e preservar o Panel 1.
4. Validação no GA36: abrir A33PM, gerar novo relatório e conferir devfreq/OPP/reguladores/clocks; executar benchmark; encaminhar resumo e logs; executar captura GP/PP apenas depois de conferir o benchmark normal.
5. Trabalho Mesa/GPIR/PPIR: não aplicar otimizações ao compilador sem os logs reais e um caso reproduzível; qualquer patch será isolado, comparado com baseline e validado visualmente nos jogos.
6. Controle CPU/GPU e overclock: permanece bloqueado. Não alterar frequência, governor, tensão, OPP, Device Tree, kernel, PLL/CCU ou MMIO. A liberação dependerá de identificação elétrica/OPPs/limites térmicos e estabilidade na GA36-MB V1.2.


### 18/12/2026 — Revisão aprofundada da CI e correções de Buildroot
- Avaliação das execuções #49–#59. Nenhuma delas ainda gerou artefato instalável. Os pacotes dos builds anteriores #2–#4 não contêm todas as funcionalidades atuais e não devem ser usados como versão final.
- Runs #49 e #50: falha antes da compilação C++/Mesa por continuação incorreta do shell no comando printf aninhado em docker bash -lc; shell tentou executar uma opção Kconfig como comando.
- Run #53: comprovado pelos logs que a CI ainda executava o bloco inline antigo, embora a tentativa de migrá-lo para script separado tivesse sido gravada em commit posterior. O workflow foi refeito e o passo compile foi confirmado por leitura de volta.
- Run #54: o helper externo passou a ser executado, mas o .config final descartou BR2_PACKAGE_GLMARK2=y; o novo símbolo Kconfig customizado não apareceu no resultado resolvido. A análise do Buildroot mostrou que o flavor DRM/GLESv2 tinha dependências extras de GBM/UDEV/threads que não são requisito para EGL surfaceless.
- Run #55/56: tentativas de habilitar a opção nativa de DRM como gate mantiveram o pacote desabilitado. A revisão identificou que printf '%s\\n' dentro do script escrito no GitHub havia preservado duas barras invertidas, escrevendo \\n literal em vez de gerar uma linha por opção Kconfig.
- Run #57: preparação do pacote glmark2 falhou ainda antes de make; foram adicionados marcadores por etapa e verificações explícitas dos arquivos Makefile/Config.in temporários.
- Correção vigente no helper scripts/ci-build-a33pm-buildroot.sh (commit 1a2b1c784ced8b84e1bbc4b473c84020fd6b6bdc): printf com uma única barra invertida real (%s\n), diagnóstico da configuração Kconfig, remove somente o gate depends on BR2_PACKAGE_GLMARK2_FLAVOR_ANY do pacote no Buildroot descartável, remove o bloco de flavor DRM do Makefile temporário e compila exclusivamente null-glesv2 com libgles/libegl. O fonte upstream permanece fixado em 22c527cb0556f3a1ac4445aaa52cc532760928d5. Nenhuma dessas alterações modifica o repositório GoodLuckOS original; elas ocorrem apenas na cópia descartável dentro do CI.
- A sintaxe dos três scripts shell e do helper Bash foi validada pelo passo preflight no runner antes de iniciar o contêiner.
- Run #59, ID 50195487446, commit do projeto 1a2b1c784ced8b84e1bbc4b473c84020fd6b6bdc: checkout, preparação, pin do glmark2, validação dos scripts e construção do contêiner aprovados; a etapa de compilação ARMv7 está em execução na última consulta. Ainda sem artefato/resultado final.
- Critério de aprovação mantido: confirmar .config resolvido, build de A33PM e glmark2 null-GLES2, existência de lima_dri.so e assets, inspeção de ELF ARM32, closure de bibliotecas, ZIP HOME, SHA-256 e upload do artefato. Não instalar até todas as verificações passarem.


### 18/12/2026 — Causa raiz do run #59 e correção Mesa megadriver
- O log completo do run #59 (ID 50195487446) confirmou que o código C++ do A33PM compilou e foi instalado no target ARMv7; o Mesa 26.1.8 também compilou o driver Gallium Lima e gerou `libgallium-26.1.8.so`; glmark2 null-glesv2 compilou e instalou o executável e todos os assets.
- A falha do run #59 ocorreu na verificação pós-`make`: o helper exigia `/usr/lib/dri/lima_dri.so`, porém este Mesa usa o modelo megadriver e colocou `libgallium-26.1.8.so` em `/usr/lib`. O driver Lima já estava dentro do megadriver; faltava o alias DRI convencional esperado pelo loader e pela montagem do overlay.
- Correção commitada no helper: identificar exatamente um `libgallium-*.so`, criar o alias `/usr/lib/dri/lima_dri.so -> ../libgallium-*.so` somente no target descartável do CI, resolver/verificar o destino, validar executável A33PM, libimgui, binário/assets glmark2 e registrar hashes do driver e benchmark. Nenhum arquivo do cartão ou do sistema GoodLuckOS instalado é alterado.
- Run #60 (ID 50203410066) reprovado no preflight, antes do contêiner, devido a escapes extras nos parênteses do comando de diagnóstico `find` introduzido na primeira versão da correção. A causa foi corrigida com diagnóstico por `find | grep`; não foi erro C++/Mesa.
- Run #61 (ID 50203482107), commit `c265a99984d287f06b86d661240b58c9c9ac088c`: preflight, contêiner e início da compilação ARMv7 passaram; compilação ainda em andamento na última consulta.
- Run #62 (ID 50203517175), commit `eb4b50820fa4428d2cc8d65a25ca4df9aae0efe4`: disparado após remover um bloco de metadados duplicado do helper; aguardando execução na última consulta.
- Critério de aprovação inalterado: completar montagem do HOME overlay, inspecionar ELF ARM32, fechar dependências de SDL2/ImGui e Mesa/Lima, confirmar o alias Lima empacotado, gerar ZIP e SHA-256 e revisar os artefatos antes de qualquer instalação.


### 18/12/2026 — Compilação ARMv7 aprovada; empacotamento em revisão
- Runs #61 (ID 50203482107) e #62 (ID 50203517175) concluíram com sucesso a etapa **Compile A33PM for ARMv7**. Os logs mostram o binário A33PM, `libimgui.so`, `glmark2-es2-null`, os assets glmark2 e o driver Mesa Lima sendo gerados/instalados.
- A etapa **Assemble HOME overlay and inspect binary** falhou nos dois runs. O log mostra o alias Lima criado e as verificações dos cinco arquivos principais aprovadas. A falha ocorreu durante a montagem do fechamento de dependências dinâmicas do runtime privado glmark2/Mesa; os dois logs antigos não registraram o comando/arquivo exato que encerrou o shell, portanto não se atribui uma dependência específica sem evidência.
- Correção no workflow: resolver dependências recursivamente com saída explícita por biblioteca, iniciar a fila também com EGL/GLES/DRM (bibliotecas que podem ser carregadas por `dlopen` e não constar em DT_NEEDED do executável), procurar dependências em `/usr/lib`, `/lib` e `/usr/lib/dri`, validar links quebrados e imprimir diagnóstico detalhado. Foi incluído trap para indicar linha e comando exatos em uma eventual falha.
- Run #63 (ID 50281768236), iniciado a partir da revisão do empacotamento, passou por checkout, preparação das fontes, preflight e está construindo o contêiner Buildroot. A etapa de compilação e a montagem do overlay ainda não começaram na última consulta.
- O pacote ZIP só será considerado pronto após sucesso de todas as etapas, presença do artefato no GitHub, conferência do SHA-256 e inspeção do conteúdo do ZIP e dos ELF ARMv7. Não instalar sobre o microSD Panel 1.


### 18/12/2026 — Run #63: causa raiz do overlay e correção das bibliotecas-raiz
- Run #63 (ID 50281768236; commit anterior ao patch) concluiu a compilação ARMv7 do A33PM, glmark2-es2-null e Mesa/Lima. A falha ficou restrita à montagem/validação do HOME overlay; nenhum artefato foi publicado.
- O log detalhado demonstrou que o resolver colocava as bibliotecas-raiz libEGL.so.1, libGLESv2.so.2 e libdrm.so.2 na fila de leitura ELF, mas só copiava suas dependências DT_NEEDED. Assim, analisava os arquivos reais e mesmo assim não criava os nomes SONAME obrigatórios dentro de glmark/lib. A checagem final falhava em libEGL.so.1.
- Correção commitada no workflow em 77cb51a6a1c22310b733033627b3c4b227eef1c9: resolver cada biblioteca-raiz, copiar seu arquivo ELF real para glmark/lib, recriar o link SONAME quando necessário, registrar a origem e colocar o arquivo do próprio overlay na fila de varredura. O fechamento dinâmico passa a incluir tanto as três raízes quanto suas dependências.
- A nova execução automática é a #65 (run ID 50293655910), disparada pelo commit da correção. Ela precisa passar por compilação, montagem, inspeção ELF ARMv7, ZIP, SHA-256 e upload antes de considerar o pacote instalável. A execução #64 (ID 50281791248) pertence ao commit anterior e não valida a correção acima.
- Nenhum cartão deve ser alterado enquanto não houver artefato final aprovado e inspecionado. Preservar integralmente o cartão Panel 1.


### 18/12/2026 — Run #65 aprovado; artefato baixado e inspecionado
- Run #65 (ID 50293655910), commit A33PM `77cb51a6a1c22310b733033627b3c4b227eef1c9`, concluiu com sucesso todas as 11 etapas principais: preflight, contêiner Buildroot, compilação ARMv7, montagem HOME overlay, inspeção ELF, procedência e upload.
- A compilação gerou A33PM e glmark2 como ELF32 ARM EABI5 hard-float; confirmou o megadriver Mesa `libgallium-26.1.8.so` por meio do módulo DRI Lima e reuniu EGL/GLES/DRM/GBM, dependências recursivas, SDL2, ImGui e assets glmark2.
- Correção de empacotamento validada no log: as bibliotecas-raiz `libEGL.so.1`, `libGLESv2.so.2` e `libdrm.so.2` foram copiadas sob seus SONAMEs para `glmark/lib` e analisadas recursivamente. O fechamento resultou em 20 entradas de bibliotecas de runtime, sem dependências ELF não resolvidas entre os componentes Mesa/Lima/glmark2.
- Artefato GitHub: `A33-Performance-Manager-HOME`, ID `17229917177`, 20.674.760 bytes; disponível até 17/01/2027. Digest do ZIP externo do artifact: `263a928881aca0132f30006b55ccef841132e29fec762b7fce5f1c6c94693f5e`.
- O ZIP interno `A33-Performance-Manager-HOME.zip` foi baixado e testado localmente: `unzip -t` sem erros; hash SHA-256 calculado e conferido com `SHA256SUMS.txt`: `582fc4d5ee5001df355b5b83fc375d5f35186d40cfac904c87f666df6a7a7aa2`.
- Inspeção do conteúdo confirmou 182 entradas, executáveis e scripts presentes, permissões de execução preservadas, arquivos de menu Puppy, assets e driver DRI ARM32; os quatro scripts shell foram validados com `sh -n`. As dependências do app/SDL2/ImGui também foram revisadas estaticamente; libc, libm, libgcc_s, libstdc++ e loader são providos pelo sistema base.
- Limite da validação: CI/ELF/ZIP estão aprovados, mas não foi feito teste de execução gráfica no hardware GA36. A instalação e primeiro teste no cartão experimental de 256 GB ainda são necessários. Cartão Panel 1 permanece preservado.
- Instalação: fazer backup da pasta `.local` existente na partição HOME, extrair o pacote e mesclar a pasta `.local` do overlay na raiz da HOME. Nunca substituir/apagar a pasta `.local` inteira. Abrir pelo menu System > A33 Performance Manager. A versão permanece somente leitura para frequência, tensão, governor, OPP, Device Tree, kernel e boot.
