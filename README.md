# GA36 Control Center

Aplicativo gráfico complementar para GoodLuckOS / GA36-MB. O projeto compila um monitor de hardware C++/SDL2/Dear ImGui e um benchmark OpenGL ES 2.0 para ARM Cortex-A7, usando a mesma estrutura Buildroot do GoodLuckOS selecionado no workflow.

## Compilação online

1. Abra a aba **Actions** deste repositório.
2. Selecione **Build GA36 Control Center**.
3. Clique em **Run workflow**. O padrão é `ddfilho2-art/goodluckOS` na branch `integration/ga36-suite`; ambos podem ser alterados nos parâmetros do workflow.
4. Ao terminar, baixe o artefato `GA36-Control-Center-HOME` da execução.

O workflow clona o repositório/ref escolhido em uma pasta temporária, registra o pacote de forma idempotente e compila `ga36-control-center` e `ga36-gpu-benchmark` com as dependências dessa base. Não modifica o repositório clonado, não compila o kernel nem gera uma imagem completa; também não grava nada no cartão SD. Quando o pacote já estiver integrado ao GoodLuckOS, o workflow reutiliza essa configuração sem duplicar entradas.

## Instalação

1. Baixe `GA36-Control-Center-HOME.zip` e extraia no Windows.
2. Abra a pasta `GA36-Control-Center-HOME` extraída.
3. Copie a pasta `.local` para a raiz da partição `HOME` do microSD. Se já existir `.local`, mescle as pastas; não substitua nem apague o conteúdo existente.
4. Ejete o cartão com segurança e ligue o console.
5. No Puppy, abra **System → GA36 Control Center**.

O registro usa o formato modular `.puppy`, carregado de `/home/player/.local/share/applications/`. O pacote leva também a versão de `libimgui.so` produzida pelo mesmo build, carregada apenas pelo lançador local; não substitui a biblioteca do sistema. Não depende de USB Network, SSH ou mudanças na instalação do Puppy.

## Escopo experimental 0.3.0

O aplicativo é somente de leitura: lê `/proc`, `/sys`, informações de SDL e metadados padrão do Linux. Não modifica frequências, governadores, kernel, módulos, drivers de vídeo, energia ou configurações dos emuladores.

A interface apresenta CPU, memória/ZRAM, GPU/DRM, bateria, temperatura, áudio, armazenamento e estado do sistema. A página GPU informa apenas os dados que o sistema realmente disponibiliza; não inventa uso percentual quando o driver não fornece esse contador.

O GPU Lab executa um processo independente com contexto OpenGL ES 2.0 real, mede FPS e tempos de quadro (percentis) e grava resultados em `gpu-results.jsonl`. O snapshot CMA/Lima é somente de leitura. A aplicação registra logs com rotação limitada e identifica a proveniência da compilação.

O launcher carrega uma cópia privada da `libimgui.so` dentro do diretório do aplicativo, sem substituir a biblioteca do sistema. A compilação ARM bem-sucedida ainda não comprova funcionamento no console físico, nem corrige ou seleciona drivers Mali/Lima.

A compilação bem-sucedida ainda precisa ser validada no console físico. Consulte `BUILD.md` e `CHANGELOG.md` para detalhes.
