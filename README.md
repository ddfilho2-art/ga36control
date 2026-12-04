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
5. No Puppy, abra **System → GA36 Control Center**.

O registro usa o formato modular `.puppy`, carregado de `/home/player/.local/share/applications/`. O pacote leva também a versão de `libimgui.so` produzida pelo mesmo build, carregada apenas pelo lançador local; não substitui a biblioteca do sistema. Não depende de USB Network, SSH ou mudanças na instalação do Puppy.

## Escopo da primeira versão

O aplicativo é somente de leitura: lê `/proc`, `/sys`, informações de SDL e metadados padrão do Linux. Não modifica frequências, governadores, kernel, módulos, drivers de vídeo, energia ou configurações dos emuladores.

A página GPU informa inicialmente o driver DRM, backend/renderizador SDL, aceleração reportada pelo SDL e bibliotecas gráficas mapeadas no processo. A consulta direta de strings OpenGL/EGL e contadores de utilização depende de uma segunda etapa de instrumentação no dispositivo; esta versão não inventa esses valores.

A compilação bem-sucedida ainda precisa ser validada no console físico. Consulte `BUILD.md` e `CHANGELOG.md` para detalhes.
