# GPU Driver Manager — Arquitetura inicial

## Objetivo
Selecionar um renderer Mesa no GA36 Control Center, persistir a escolha em HOME e ativá-la após reboot. O componente deve ser modular, reversível e independente do sistema-base.

## Modelo de estado
- selected_profile: escolha do usuário para a próxima inicialização.
- active_profile: perfil efetivamente usado pelo processo gráfico, detectado após preflight.
- last_good_profile: último perfil que passou no preflight e foi confirmado.
- pending_reboot: diferença entre seleção e estado ativo.
- last_error: falha do último preflight ou tentativa de fallback.

## Configuração proposta
Arquivo HOME em diretório do aplicativo, com formato simples KEY=VALUE e IDs restritos:
~~~ini
selected_profile=lima
active_profile=lima
last_good_profile=lima
schema_version=1
~~~
A implementação deve preservar atomicidade e permissões restritas. Não interpretar conteúdo como shell.

## Variáveis por perfil

### Lima
- Seleção automática do driver Lima por detecção de dispositivo Gallium; não forçar renderer software.
- GBM_BACKENDS_PATH somente quando o overlay precisar localizar dri_gbm.so.
- LD_LIBRARY_PATH restrito ao prefixo versionado do overlay, sem contaminar bibliotecas globais.

### Softpipe
- LIBGL_ALWAYS_SOFTWARE=1
- GALLIUM_DRIVER=softpipe

### Softpipe + LLVM
- GALLIUM_DRIVER=softpipe
- SOFTPIPE_USE_LLVM=1
- Requer Mesa compilado com LLVM habilitado e suporte verificado na versão exata.

### LLVMpipe
- LIBGL_ALWAYS_SOFTWARE=1
- GALLIUM_DRIVER=llvmpipe
- Requer llvmpipe presente, LLVM com backend ARM de 32 bits, JIT executável e dependências compatíveis com ABI ARM hard-float.

As variáveis acima são ponto de partida. O helper deve limpar variáveis incompatíveis herdadas antes de exportar o perfil final.

## Cadeia de inicialização
O GoodLuckOS usa o supervisor /usr/local/bin/appctl; no caminho de spawn, executa:
~~~sh
su -l -s /bin/sh player -c "$command"
~~~
Isso pode permitir um ponto único de configuração por sessão de login. Antes de usar ~/.profile, /etc/profile ou /etc/profile.d, confirmar a implementação BusyBox su, o shell configurado e os arquivos realmente carregados. A aplicação deve preferir uma integração HOME reversível, sem editar appctl nem os launchers dos emuladores.

## Preflight e fallback
1. Ler a seleção como dado, validar ID na whitelist.
2. Verificar que o pacote do renderer existe e corresponde à arquitetura.
3. Executar EGL/GLES probe isolado com o ambiente do perfil.
4. Validar retorno, GL_RENDERER esperado e operação de render/readback.
5. Em sucesso, marcar o perfil como ativo e atualizar last_good.
6. Em falha, selecionar last_good (inicialmente Lima), registrar erro e exportar ambiente de fallback.
7. Se Lima também falhar, limpar overrides e permitir o caminho original do sistema; nunca deixar o boot preso num perfil experimental.

O probe precisa testar o renderer realmente escolhido. Um GL_RENDERER contendo o nome esperado, isoladamente, não substitui um teste funcional de renderização.

## GUI
A página GPU terá:
- perfil ativo;
- perfil selecionado para próximo boot;
- lista de perfis instalados/validados;
- aviso de perfil experimental;
- botão aplicar;
- aviso reboot pendente;
- resultado da última validação e opção de abrir relatório.

A GUI não escreve em sysfs nem troca módulos. Não deve executar comandos arbitrários. O reboot só será habilitado após verificar o mecanismo de autorização existente e exigir confirmação explícita.

## Build
A compilação Mesa existente tem -Dllvm=disabled. Criar outra variante/saída para LLVM, sem substituir o baseline:
- habilitar LLVM e o backend ARM de 32 bits;
- verificar JIT e instruções disponíveis no Cortex-A7;
- avaliar tamanho de binários, dependências, RAM e tempo de compilação;
- não misturar bibliotecas LLVM e Mesa em um prefixo não versionado.

## Não objetivos da primeira versão
- Hibridização automática Lima+CPU dentro do mesmo frame.
- Instalar ou atualizar kernel, firmware, módulos DRM ou Device Tree.
- Substituir /usr/lib, RetroArch ou emuladores.
- Exibir perfis que ainda não passaram no preflight ARM.
