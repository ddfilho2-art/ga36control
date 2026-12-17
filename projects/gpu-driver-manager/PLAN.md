# GPU Driver Manager — Plano de desenvolvimento

**Estado:** GDM-001 em andamento; arquitetura inicial definida; implementação ainda não iniciada.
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
| softpipe-llvm | Softpipe + LLVM | Softpipe com SOFTPIPE_USE_LLVM=1; exige build Mesa/LLVM habilitado e confirmação no código da versão | Experimental |
| llvmpipe | LLVMpipe — CPU + LLVM JIT | LIBGL_ALWAYS_SOFTWARE=1, GALLIUM_DRIVER=llvmpipe | Experimental; backend ARMv7/JIT precisa ser provado |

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
5. A integração com o perfil de login só será implementada depois de confirmar no código e em teste que o shell de login lê o arquivo de ambiente escolhido.
6. A troca será aplicada após reinicialização, como solicitado, para garantir que launcher e jogos herdem o mesmo ambiente.

Não presumir que /etc/profile.d ou ~/.profile sejam carregados sem verificar a cadeia real de inicialização. Preferir integração HOME reversível; se exigir alteração global, ela deverá ser isolada, respaldada e removível.

## 5. Segurança e recuperação

- Lima permanece como último perfil funcional e padrão inicial.
- A configuração será escrita atomicamente (arquivo temporário + rename).
- Manter separadas as variáveis selected_profile e active_profile.
- Na inicialização, executar preflight específico para o perfil pendente.
- Se o preflight falhar, reverter automaticamente para o último perfil aprovado, registrar a causa e iniciar com Lima.
- Não substituir /usr/lib, /usr/bin/retroarch, kernel, módulos, firmware, boot ou DTB.
- Não alterar a partição Linux para instalar o Control Center; instalar os componentes de interface/estado em HOME.
- Nenhuma troca será considerada aprovada antes de testes no cartão experimental com rollback comprovado.

## 6. Diagnóstico

Relatório por tentativa em:
/home/player/.local/share/ga36-control-center/reports/

Registrar pelo menos: timestamp, perfil selecionado, perfil ativo, arquitetura/ABI, versão Mesa, bibliotecas carregadas, EGL_VENDOR/EGL_VERSION, GL_VENDOR/GL_RENDERER/GL_VERSION, extensões relevantes, retorno do preflight, erro e fallback aplicado.

## 7. Plano por etapas

### GDM-001 — Inventário de inicialização
- Confirmar como su -l carrega perfis do usuário no GoodLuckOS.
- Confirmar caminho de reboot autorizado e permissões existentes.
- Inspecionar wrappers/launchers e garantir que não há ambiente Mesa específico sobrescrevendo o perfil.
- Saída: desenho definitivo do ponto de ativação, sem alteração do sistema.

### GDM-002 — Contrato de perfis e serviço
- Implementar ferramenta CLI para listar, selecionar, validar e reportar perfis.
- Criar config atômica e whitelist.
- Implementar preflight e fallback seguro para Lima.
- Testes de shell/host e casos de arquivo ausente/corrompido.

### GDM-003 — Integração com GUI
- Adicionar página Vídeo ao GA36 Control Center.
- Mostrar selecionado versus ativo.
- Aplicar escolha, solicitar reinicialização e exibir estado/relatório.
- Não executar reboot até validar permissões e fluxo de confirmação.

### GDM-004 — Build e pacote HOME
- Atualizar receita Buildroot e workflow.
- Incluir binário, scripts, documentação, manifest e hashes.
- Compilar ARMv7 hard-float e inspecionar ELF/dependências.
- Não publicar como instalador aprovado antes dos testes.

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
