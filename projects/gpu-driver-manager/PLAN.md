# GPU Driver Manager — Plano de desenvolvimento

**Estado:** GDM-004 em andamento; helper, UI, hook, testes de recuperação e integração CI implementados; compilação ARM atual em execução.
**Branch:** feature/gpu-driver-manager
**Base:** project/a33-performance-manager
**Repositório:** https://github.com/ddfilho2-art/ga36control
**Objetivo:** acrescentar ao GA36 Control Center uma página de seleção e diagnóstico de renderizadores Mesa, com ativação após reinicialização e recuperação automática.

## 1. Escopo

O GPU Driver Manager será um módulo do GA36 Control Center. O aplicativo continuará independente do GoodLuckOS: será compilado como pacote adicional Buildroot e entregue por instalador HOME. O sistema-base, o kernel, o boot, o Device Tree e as bibliotecas globais não serão substituídos.

A primeira versão terá seleção global de perfil. Seleção por aplicativo fica para uma fase posterior.

## 2. Perfis planejados

| ID | Nome | Configuração Mesa | Estado |
|---|---|---|---|
| lima | Lima — Mali-400 | Renderer Gallium Lima, caminho GPU; sem forçar software | Perfil padrão / referência |
| softpipe | Softpipe — CPU | LIBGL_ALWAYS_SOFTWARE=1, GALLIUM_DRIVER=softpipe | Já existe no build Mesa experimental sem LLVM |
| softpipe-llvm | Softpipe + LLVM | Softpipe com SOFTPIPE_DEBUG=use_llvm; exige build Mesa/LLVM habilitado e confirmação no código da versão | Experimental |
| llvmpipe | LLVMpipe — CPU + LLVM JIT | LIBGL_ALWAYS_SOFTWARE=1, GALLIUM_DRIVER=llvmpipe | Experimental; backend ARMv7/JIT precisa ser provado |
| system-default | Driver original GoodLuckOS | Remove overrides do experimento | Recuperação manual e automática; sempre disponível |

**Regra:** não exibir um perfil como selecionável/instalado se as bibliotecas e os recursos necessários não estiverem presentes e validados. O build Mesa atual documentado foi feito com -Dllvm=disabled; portanto, não oferece ainda LLVMpipe nem Softpipe+LLVM.

## 3. Interface

Nova página Vídeo / Driver gráfico no GA36 Control Center:

- Driver selecionado (próxima inicialização).
- Driver ativo (detectado na sessão atual).
- Disponibilidade e estado de validação de cada perfil.
- Descrição e aviso de desempenho/compatibilidade.
- Botão para selecionar e aplicar.
- Aviso de reinicialização pendente.
- Estado do último teste e resultado de recuperação.
- Acesso ao relatório de diagnóstico.

A interface nunca afirmará que um driver está ativo apenas porque foi selecionado. O renderer real será detectado por EGL/GLES/GL_RENDERER e pelo log do teste.

## 4. Arquitetura de ativação

1. A configuração persistente fica em HOME, em arquivo próprio do GA36 Control Center.
2. A escolha é validada contra uma lista fixa de IDs permitidos; nenhum comando arbitrário vindo da interface será executado.
3. A ativação é preparada para a próxima sessão de login.
4. O GoodLuckOS usa appctl, que inicia os processos de jogo/aplicativo com su -l -s /bin/sh player -c ... . Isso indica que o perfil pode ser exportado pelo ambiente de login do usuário, sem modificar cada emulador.
5. Confirmado estaticamente: BusyBox CONFIG_READPROFILE=y e appctl inicia aplicações com su -l -s /bin/sh player -c ...; o hook HOME em ~/.profile é instalado de forma reversível.
6. O hook executa o preflight uma vez por boot, registra log e exporta o ambiente para processos de login; o runtime no console ainda precisa confirmar a propagação efetiva.
7. A troca será aplicada após reinicialização, como solicitado, para garantir que launcher e jogos herdem o mesmo ambiente.

Não presumir que /etc/profile.d ou ~/.profile sejam carregados sem verificar a cadeia real de inicialização. Preferir integração HOME reversível; se exigir alteração global, ela deverá ser isolada, respaldada e removível.

## 5. Segurança e recuperação

- Lima permanece como último perfil funcional e padrão inicial.
- A configuração será escrita atomicamente (arquivo temporário + rename).
- Manter separadas as variáveis selected_profile e active_profile.
- Na inicialização, executar preflight específico para o perfil pendente.
- Se o preflight falhar, reverter automaticamente para o último perfil aprovado; se Lima também falhar, limpar overrides e usar system-default. Registrar a causa e o caminho de fallback.
- Não substituir /usr/lib, /usr/bin/retroarch, kernel, módulos, firmware, boot ou DTB.
- Não alterar a partição Linux para instalar o Control Center; instalar os componentes de interface/estado em HOME.
- Nenhuma troca será considerada aprovada antes de testes no cartão experimental com rollback comprovado.

## 6. Diagnóstico

Relatório por tentativa em:
$HOME/.local/share/ga36-control-center/reports/gpu-profile-preflight.log

Registrar pelo menos: timestamp, perfil selecionado, perfil ativo, arquitetura/ABI, versão Mesa, bibliotecas carregadas, EGL_VENDOR/EGL_VERSION, GL_VENDOR/GL_RENDERER/GL_VERSION, extensões relevantes, retorno do preflight, erro e fallback aplicado.

## 7. Plano por etapas

### GDM-001 — Inventário de inicialização — concluído estaticamente
- Confirmado CONFIG_READPROFILE=y, su -l no appctl e permissão doas existente para /sbin/reboot.
- Hook HOME reversível adicionado; propagação real ao emulador continua pendente de teste físico.

### GDM-002 — Contrato de perfis e serviço — implementado; testes CI em execução
- CLI POSIX, whitelist, persistência atômica, preflight EGL/GLES, log e fallback para último perfil funcional/system-default.
- Teste automatizado cobre seleção, disponibilidade, fallback para Softpipe e recuperação para o driver original.

### GDM-003 — Integração com GUI — implementada; build ARM pendente
- Página GPU exibe perfil selecionado, perfil validado no boot, disponibilidade e log.
- Seleção, atualização de status e reboot com confirmação explícita.

### GDM-004 — Build e pacote HOME — em validação CI
- Workflow inclui helper, hook e teste automatizado; compila ARMv7 hard-float e inspeciona ELF/dependências.
- Não publicar como instalador aprovado antes de build concluído e teste físico.

### GDM-005 — Matriz Mesa/LLVM
- Manter build Lima + Softpipe sem LLVM como baseline.
- Criar variante Mesa com LLVM habilitado, backend ARM de 32 bits, JIT e NEON quando suportado.
- Testar Softpipe+LLVM e llvmpipe em ARMv7.
- Separar falha de compilação, falha de inicialização EGL e desempenho insuficiente.

### GDM-006 — Teste físico
- Usar somente cartão de teste.
- Validar os quatro perfis que estiverem realmente disponíveis.
- Medir FPS/frametime, CPU por núcleo, RAM, temperatura, estabilidade e compatibilidade.
- Testar fallback/rollback e reinicializações repetidas.

## 8. Critérios de aceite

- Lima continua sendo inicializável e padrão.
- Seleção e perfil ativo são mostrados separadamente.
- Configuração sobrevive à reinicialização.
- Perfil indisponível é bloqueado com motivo claro.
- Perfil com preflight falho reverte para Lima sem intervenção manual.
- Nenhum arquivo global do sistema é sobrescrito.
- Build ARMv7 e pacote HOME passam por verificações de integridade.
- Teste físico e logs são registrados antes de declarar funcionalidade.

## 9. Diário de bordo

### 2026-12-16 — GDM-000 — Abertura e arquitetura inicial
- Usuário aprovou a ideia de selecionar o driver gráfico nas configurações do sistema e reiniciar para aplicar.
- Opções acordadas: Lima, LLVMpipe, Softpipe e Softpipe+LLVM.
- Inspeção do repositório ddfilho2-art/ga36control: GA36 Control Center é C++/SDL2/Dear ImGui, compilado ARMv7 pelo Buildroot; página GPU atual é somente leitura.
- Inspeção de ddfilho2-art/goodluckOS: appctl inicia launcher e aplicativos com su -l -s /bin/sh player -c ... . O rootfs-overlay contém /etc/profile.d/gallium_hud.sh, evidência de que variáveis Gallium são configuradas nessa área; ainda falta confirmar a cadeia de source do /etc/profile e a propagação efetiva para o app iniciado.
- Inspeção de doas.conf: player já tem permissão nopass para executar /sbin/reboot. Isso evita adicionar regra nova de privilégio para o botão de reinicialização; a chamada ainda deverá ser validada em runtime e precedida de confirmação na GUI.
- O appctl passa os comandos ao shell de login de player; a integração HOME deve evitar editar appctl e os launchers de emuladores.
- Criada branch isolada feature/gpu-driver-manager a partir de project/a33-performance-manager; main e o repositório GoodLuckOS não foram alterados.
- Identificado que o build Mesa 26.2.8 em curso usa LLVM desabilitado; logo, LLVMpipe e Softpipe+LLVM exigem variante de build distinta.
- Nenhuma alteração em cartão, firmware, kernel ou sistema instalado.
- Status: GDM-001 parcialmente concluído por inspeção estática. Caminho de reboot autorizado identificado em doas.conf; carregamento de perfil e preflight ainda não validados no dispositivo. Nenhum sistema/cartão alterado.
- Próxima ação: concluir GDM-001 verificando a cadeia BusyBox su/login e o carregamento de /etc/profile.d; depois implementar CLI/serviço.

## Diário de bordo — 2026-12-17 — GDM-003/GDM-004

- Revalidado o Build #40 do overlay: falha na etapa de extração do pacote libretro-cores. A causa foi a expansão de $ pelo GNU Make dentro da receita: anchors de shell em grep/sed precisavam ser escritos como $$, preservando $(@D) como variável Make.
- Corrigida a receita DOSBox para escapar apenas os anchors de shell e manter a variável automática $(@D).
- Corrigido o empacotador Mesa para copiar usr/lib/dri e exigir lima_dri.so e swrast_dri.so, além de manter LIBGL_DRIVERS_PATH nos probes e wrappers.
- A validação do workflow Mesa foi reescrita após uma edição anterior ter concatenado comandos tar e duplicado etapas de upload; agora existe uma única etapa de verificação e uma única etapa de upload, com checagem explícita dos dois módulos DRI.
- Gerenciador GA36 passou a aceitar caminhos de estado, overlay e marcador de boot substituíveis em testes isolados; adicionados logs de preflight, fallback e renderer ativo.
- Corrigido o isolamento das tentativas de preflight em subshells, evitando que variáveis Mesa de uma tentativa falha contaminem a recuperação system-default.
- Corrigida a preservação de LD_LIBRARY_PATH ao ativar overlay; recuperação system-default não injeta o caminho experimental.
- Adicionada opção manual system-default à interface para recuperação sem depender de reinstalação.
- Atualizado o controle LLVM de Softpipe para SOFTPIPE_DEBUG=use_llvm, conforme a documentação atual do Mesa; o antigo SOFTPIPE_USE_LLVM foi retirado da ativação normal. Perfis LLVM continuam indisponíveis até build ARMv7 com feature marker e preflight.
- Criado teste tests/test-gpu-profile-manager.sh cobrindo disponibilidade, seleção, ativação no boot, fallback para Softpipe e fallback final para system-default.
- CI GA36: run #23 (commit 9f30f45...) estava pendente; runs seguintes foram disparados pelas alterações de teste/GUI. Acompanhar somente o run do HEAD final.
- CI Mesa: runs #42/#43 falharam porque o workflow YAML havia ficado malformado; workflow restaurado em commit d8878a4...; run #44 iniciou a validação; commit 76bba7c... contém a correção final de escaping Make e gerou run #46 pendente. Não declarar sucesso até validar o run #46 ou posterior.
- Nenhum cartão, firmware, partição ou sistema instalado foi alterado. Não houve teste físico.