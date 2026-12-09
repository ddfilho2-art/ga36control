# GPU Benchmark & Driver Manager — GA36 Control Center 0.3.0

## Objetivo

Adicionar uma área de diagnóstico gráfico ao GA36 Control Center sem alterar o comportamento do monitor atual. A tela principal continua usando o SDL2 + SDLRenderer2 do GoodLuckOS. Ao selecionar um teste, o Control Center encerra seu loop, destrói o renderer e a janela, finaliza o SDL e somente então substitui o executável atual pelo binário de benchmark GLES. Assim, os recursos DRM/KMS do monitor são liberados antes da inicialização SDL/EGL do benchmark.

## Estado verificado na base GoodLuckOS consultada

- A configuração atual habilita Mesa, Gallium Lima, EGL e OpenGL ES.
- A configuração consultada não habilita Softpipe.
- O monitor atual usa SDL_Renderer acelerado quando disponível; isso não identifica sozinho a versão OpenGL/OpenGL ES nem mede o desempenho do driver Mesa.
- Portanto, Lima é a opção de hardware atualmente configurada. Softpipe só poderá aparecer como opção selecionável depois de incluído no build e confirmado no dispositivo.
- Não presumir que um nome de driver listado em uma biblioteca esteja ativo. O benchmark deve registrar o renderer real retornado pelo contexto gráfico.

## Seletor de renderizador

A lista será construída dinamicamente com base no que o dispositivo realmente disponibilizar:

1. **Automático / padrão do sistema** — não define variáveis; registra o renderer escolhido pelo Mesa.
2. **Lima (Mali-400)** — opção de aceleração de hardware quando o dispositivo confirmar o renderer Lima.
3. **Softpipe (CPU)** — opção experimental quando o build incluir Softpipe e o contexto confirmar esse renderer.
4. **Outros renderizadores** — somente listar se forem detectados e testáveis; não exibir opções fictícias.

A seleção não muda configuração global, arquivos do sistema, kernel ou módulos. O Control Center encerra completamente o SDL antes de iniciar o executável de teste; o benchmark grava seus resultados e o usuário pode reabrir o monitor depois. Nunca definir MESA_GL_VERSION_OVERRIDE ou MESA_GLES_VERSION_OVERRIDE para simular suporte.

## Níveis de teste

### Básico — inicialização e desenho 2D

- Criar contexto EGL/OpenGL ES compatível com o caminho disponível.
- Limpar framebuffer e desenhar triângulos/quads simples.
- Testar upload e amostragem de uma textura pequena.
- Medir FPS, tempo por frame, falhas de contexto e estabilidade.
- Duração padrão: 15 segundos após aquecimento.

### Intermediário — carga gráfica

- Texturas maiores, múltiplas texturas, blending alfa e operações de framebuffer.
- Shaders compatíveis com a API/contexto realmente criado.
- Resolução fixa e carga reproduzível.
- Medir FPS médio, mediana e percentis de frame time, uso de CPU e memória.
- Duração padrão: 30 segundos após aquecimento.

### Avançado — cena 3D real

- Malha 3D rotativa com profundidade (depth test), iluminação, textura e shaders.
- Renderização off-screen e apresentação no display.
- Testar recursos por API, sem confundir OpenGL desktop com OpenGL ES.
- Medir FPS médio, 1% low, frame time p50/p95/p99, uso de CPU, memória e temperatura disponível.
- Duração padrão: 60 segundos após aquecimento.

## APIs e compatibilidade

OpenGL desktop e OpenGL ES são APIs diferentes e devem aparecer em trilhas separadas. O teste OpenGL desktop 3.0 só será oferecido se o Buildroot/Mesa for compilado com suporte desktop GL e o contexto EGL desktop puder ser criado. A configuração atual consultada declara EGL e GLES, mas não comprova por si só desktop OpenGL 3.0.

Lima na Mali-400 é o baseline de hardware. Não anunciar GLES 3.x ou OpenGL 3.x no Lima por override. Softpipe é rasterizador por CPU; pode ampliar compatibilidade, mas o custo de desempenho precisa ser medido.

## Resultado e comparação

Cada execução deve registrar:
- versão do GA36 Control Center e commit GoodLuckOS usado na compilação;
- driver solicitado e renderer/vendor/version efetivamente retornados;
- API e versão de contexto realmente criada;
- resolução, duração e nível do teste;
- FPS médio, 1% low, frame time p50/p95/p99;
- CPU%, RAM, temperatura e erros, quando disponíveis;
- resultado: aprovado, parcial ou falhou.

Comparações só são válidas com a mesma resolução, nível, duração, API e estado de VSync. Exibir aviso quando uma métrica não estiver disponível. Não transformar falta de telemetria em zero.

## Segurança e isolamento

- O monitor existente permanece SDLRenderer2; não forçar um driver gráfico no processo principal.
- O benchmark é um executável separado, iniciado pelo Control Center com ambiente restrito.
- Não escrever em /etc, /boot, partições de firmware ou configurações de emuladores.
- Não mudar frequência, governor, kernel ou módulos.
- Lima permanece o padrão. O modo software é opt-in.
- Não substituir bibliotecas gráficas do sistema por cópias avulsas.

## Critérios de aceite 0.3.0

1. O seletor só mostra renderizadores realmente disponíveis.
2. O teste básico executa e salva resultados.
3. Os testes intermediário e avançado indicam claramente a API exigida.
4. O teste avançado renderiza uma cena 3D real, não apenas uma animação 2D.
5. OpenGL desktop 3.0 só aparece como disponível após criação e validação de contexto real.
6. O benchmark só começa depois que o Control Center liberou a janela SDL/DRM; ao terminar, o usuário pode reabrir o Control Center para consultar o histórico.
7. O modo padrão continua usando o caminho gráfico original do GoodLuckOS.
8. A compilação ARMhf é validada no GitHub Actions; o comportamento final ainda exige teste no console físico.
