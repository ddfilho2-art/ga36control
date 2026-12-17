# GA36 Control Center

Aplicativo gráfico complementar para GoodLuckOS / GA36-MB. O projeto compila um monitor de hardware C++/SDL2/Dear ImGui para ARM Cortex-A7 usando a estrutura Buildroot oficial do GoodLuckOS.

## Compilação online

1. Abra a aba **Actions** deste repositório.
2. Selecione **Build GA36 Control Center**.
3. Clique em **Run workflow** e mantenha `goodluckos_ref` como `main`.
4. Ao terminar, baixe o artefato `GA36-Control-Center-HOME` da execução.

O workflow clona o GoodLuckOS em uma pasta temporária, registra o nosso pacote no Buildroot apenas durante a compilação e constrói somente `ga36-control-center` e suas dependências. Não modifica o repositório original, não gera uma imagem completa e não grava nada no cartão SD.

## Instalação

1. Baixe `GA36-Control-Center-HOME.zip` e extraia no Windows.
2. Abra a pasta `GA36-Control-Center-HOME` extraída.
3. Copie a pasta `.local` para a raiz da partição `HOME` do microSD. Se já existir `.local`, mescle as pastas; não substitua nem apague o conteúdo existente.
4. Ejete o cartão com segurança e ligue o console.
5. No Puppy, abra **System → GA36 Control Center**. Na primeira abertura, o programa instala automaticamente um hook reversível no `~/.profile` para ativar o perfil gráfico escolhido após o próximo reboot.
6. Na aba **GPU**, selecione um perfil disponível e confirme a reinicialização.

O registro usa o formato modular `.puppy`, carregado de `/home/player/.local/share/applications/`. O pacote leva também a versão de `libimgui.so` produzida pelo mesmo build, carregada apenas pelo lançador local; não substitui a biblioteca do sistema. Não depende de USB Network, SSH ou mudanças na instalação do Puppy.

## Seletor de renderizador gráfico

A aba GPU inclui o seletor de perfis. A seleção é persistida em HOME e aplicada na próxima inicialização por um hook de login BusyBox ash. O hook é instalado automaticamente na primeira abertura do Control Center e pode ser removido com `sh ~/.local/bin/uninstall-gpu-profile-hook.sh`.

Lima e Softpipe só ficam selecionáveis quando o overlay Mesa isolado estiver instalado. LLVMpipe e Softpipe+LLVM aparecem como indisponíveis até existir uma compilação LLVM ARMv7 validada. O perfil adicional **Driver padrão do GoodLuckOS** mantém o caminho original e serve como recuperação manual. O gerenciador distingue perfil selecionado do perfil validado no boot, executa um preflight EGL/GLES na primeira sessão após o reboot, grava o relatório em `~/.local/share/ga36-control-center/reports/gpu-profile-preflight.log` e reverte para o último perfil funcional; se Lima também falhar, limpa os overrides e usa o driver original.

O seletor não altera kernel, módulos, firmware, boot, Device Tree, RetroArch global ou bibliotecas em `/usr/lib`. A configuração do usuário fica em HOME; as bibliotecas Mesa do experimento ficam isoladas em `/opt/goodluckos-gpu`. O hook de login pode ser removido com `sh ~/.local/bin/uninstall-gpu-profile-hook.sh`.

A página GPU informa inicialmente o driver DRM, backend/renderizador SDL, aceleração reportada pelo SDL e bibliotecas gráficas mapeadas no processo. A consulta direta de strings OpenGL/EGL e contadores de utilização depende de uma segunda etapa de instrumentação no dispositivo; esta versão não inventa esses valores.

A compilação bem-sucedida ainda precisa ser validada no console físico. Consulte `BUILD.md` e `CHANGELOG.md` para detalhes.
