# Prontidão DVFS da GPU — GA36-MB A33

## Evidência do equipamento

O relatório fornecido identificou:
- Device Tree model `GA36-MB A33`, compatible `ga36mb,ga36mb-a33-handheld` / `allwinner,sun8i-a33`.
- Mensagem de inicialização Lima: `_opp_set_regulators: no regulator (mali) found`.
- O relatório original não incluiu o conteúdo de `/sys/class/devfreq`; logo não prova se o dispositivo Lima está ou não registrado em devfreq. A próxima coleta já inclui a árvore devfreq, metadados DRM, clocks de debugfs e propriedades OPP/supply/clock do Device Tree em hexadecimal.
- O regulador `vdd-cpu` foi reportado em 1,32 V por sysfs. Isso não é medição física nem demonstra a capacidade elétrica da GPU.

## O que o aplicativo coleta

A aba GPU e o relatório consultam os diretórios expostos em `/sys/class/devfreq`: nome do dispositivo, governor, frequência corrente, limites e estatísticas disponíveis. A inspeção também inclui metadados DRM quando o kernel os expõe.

A mensagem sobre o regulador `mali` é uma pista para verificar a propriedade `operating-points-v2` e o regulador associado no Device Tree; isoladamente, ela não significa que a GPU esteja sem alimentação, nem prova que devfreq não foi registrado. O app e o coletor apenas leem as propriedades expostas pelo Device Tree; não alteram nem extraem um DTB para gravá-lo de volta.

## Critérios antes do controle de frequência

O controle GPU fica bloqueado até que seja possível confirmar:
1. Dispositivo devfreq identificado inequivocamente como Lima/GPU e interface de frequência operante.
2. Tabela OPP do Device Tree e frequências efetivamente aceitas pelo kernel.
3. Regulador associado ao domínio GPU e valores de tensão válidos, sustentados por evidência confiável da placa GA36-MB V1.2.
4. Sensores e limites térmicos apropriados à placa.
5. Comportamento sob carga e procedimento de recuperação seguro.

Não gerar nem inserir OPPs especulativos e não tentar aumentos percentuais de clock sem os pontos de operação e a tensão correspondente. Não escrever em sysfs, Device Tree, CCU/PLL ou MMIO nesta fase.

## Referências

- Linux devfreq: https://docs.kernel.org/driver-api/devfreq.html
- Devicetree OPP bindings: https://github.com/devicetree-org/dt-schema/blob/main/dtschema/schemas/opp/opp-v2-base.yaml
- Mesa Lima: https://docs.mesa3d.org/drivers/lima.html


## Estado do benchmark

O A33 usa dois blocos DRM diferentes: Lima é o renderer Mali-400 e o display Allwinner é servido separadamente por `sun4i-drm`. A documentação oficial do Mesa explica esse desenho e o uso de KMSRO para apresentar buffers do renderer em um display separado: https://docs.mesa3d.org/drivers/lima.html.

Por isso, o glmark2 foi alterado para o backend `null-glesv2` com EGL surfaceless e FBO off-screen. Esse backend requer `EGL_MESA_platform_surfaceless`; o fonte upstream declara essa exigência: https://github.com/glmark2/glmark2/commit/a9aaad68cbab1bced800c4333cf6d972c33aa092. O CI fixa uma versão upstream que contém esse backend e guarda o commit no build info. O script usa `EGL_PLATFORM=surfaceless`, solicita o driver `lima` e só aceita pontos quando `GL_RENDERER` identifica Lima/Mali-4xx. Se não identificar, o teste é rejeitado e não gera baseline.

O controle de frequência GPU permanece bloqueado até que a próxima coleta identifique a interface devfreq, os OPPs, os reguladores e os clocks da GA36-MB V1.2.
