# Pesquisa técnica — Allwinner A33 / CPU overclock

Data da pesquisa inicial: 16/12/2026.

## 1. SoC e CPU

O datasheet Allwinner A33 confirma quatro núcleos ARM Cortex-A7 e suporte a DVFS. O documento não fixa uma frequência operacional máxima da CPU em MHz. A faixa de tensão recomendada para VDD-CPU está entre 0,9 V e 1,4 V. O valor de 1,5 V consta como limite absoluto, não como recomendação de operação.

Fonte: [A33 Datasheet, release 1.1](https://www.mouser.com/datasheet/2/306/A33_Datasheet_release_1_1-3223179.pdf).

## 2. PLL_CPUX

O manual do usuário A33 descreve a geração do clock por PLL_CPUX e indica faixa de saída de 200 MHz a 2,6 GHz.

Fonte: [A33 User Manual, release 1.1](https://dl.linux-sunxi.org/A33/A33%20user%20manual%20release%201.1.pdf), seção PLL_CPUX Control Register, página impressa 37.

**Cuidado:** a faixa de saída do PLL não é uma especificação de frequência máxima operacional do núcleo Cortex-A7, nem comprova estabilidade do PMIC, trilhas, encapsulamento, dissipação ou placa GA36-MB.

## 3. Tabelas OPP localizadas

- Linux upstream: [sun8i-a33.dtsi](https://kernel.googlesource.com/pub/scm/linux/kernel/git/torvalds/linux.git/+/master/arch/arm/boot/dts/allwinner/sun8i-a33.dtsi). A tabela consultada chega a 1.008.000.000 Hz (1,008 GHz), com 1,2 V.
- Device Tree comunitário antigo: [sun8i-a33.dtsi](https://kernel.googlesource.com/pub/scm/linux/kernel/git/aia21/ntfs/+/32fe905c17f001c0eee13c59afddd0bf2eed509c/arch/arm/boot/dts/sun8i-a33.dtsi). Inclui 1.200 MHz a 1,32 V.

O segundo caso mostra que houve configuração comunitária com 1.200 MHz. Não comprova que a configuração seja adequada a todas as variantes A33, nem à placa GA36-MB específica.

## 4. CPUFreq/OPP Linux

O mecanismo adequado em espaço de usuário é CPUFreq, que trabalha com políticas, drivers e governors. As interfaces de política costumam estar em `/sys/devices/system/cpu/cpufreq/policyX/`; a aplicação deve descobrir os caminhos presentes, em vez de assumir somente `cpu0/cpufreq`.

Fonte: [Linux CPUFreq — documentação do kernel](https://docs.kernel.org/admin-guide/pm/cpufreq.html).

Os OPPs representam pares/níveis operacionais de frequência e tensão controlados pelo kernel/regulador. O aplicativo pode inspecionar esses dados, mas não deve criar uma frequência por sua conta nem escrever diretamente nos registradores do PLL.

## 5. CPUFSB

CPUFSB é um utilitário legado para Windows que seleciona o gerador de clock/PLL de placas-mãe PC e ajusta FSB. O A33 não usa FSB de PC. Será aproveitada somente a ideia de UX: mostrar status, frequências, seleção de perfis e feedback claro.

Referência descritiva: [CPUFSB — Softpedia](https://www.softpedia.com/get/Tweak/CPU-Tweak/CPUFSB.shtml).

## 6. O que ainda falta provar sobre GA36-MB

1. Driver CPUFreq ativo e política real.
2. Lista OPP efetivamente carregada e limites de clock.
3. Controlador de regulador/PMIC associado a VDD-CPU e faixa suportada.
4. Device Tree ativo e origem dos OPPs.
5. Sensores térmicos disponíveis e sua correspondência física.
6. Evidência de estabilidade e de margem térmica/elétrica em cada nível.

## 7. Conclusões

- 1.200 MHz é o baseline previamente observado no console e tem precedente comunitário, mas ainda precisa ser confirmado em inventário do sistema atual.
- 1.500 MHz permanece hipótese de pesquisa, não meta aprovada.
- PLL de 2,6 GHz e absolute maximum de 1,5 V não são metas de overclock.
- Qualquer OPP novo deve ser tratado como alteração separada de kernel/Device Tree e testado somente no cartão experimental, após a identificação da alimentação e da termalidade.


## 3A. SDK Allwinner original — níveis acima de 1.200 MHz

O repositório `realthunder/a33_lichee_tools` declara no README que contém ferramentas do SDK Allwinner A33. Em `pack/chips/sun8iw5p1/configs/y3/sys_config.fex`, a tabela DVFS documenta:

- `max_freq = 1200000000` (1.200 MHz), máximo normal configurado;
- `extremity_freq = 1344000000` (1.344 MHz), frequência extrema para benchmark/demo, com comentário `1344MHz@1460mV with radiator`;
- `LV1_freq = 1536000000` (1.536 MHz) e `LV1_volt = 1500` (1,50 V);
- `LV2_freq = 1344000000` (1.344 MHz) e `LV2_volt = 1460` (1,46 V);
- `LV3_freq = 1200000000` (1.200 MHz) e `LV3_volt = 1320` (1,32 V).

Fonte: https://github.com/realthunder/a33_lichee_tools/blob/master/pack/chips/sun8iw5p1/configs/y3/sys_config.fex

**Interpretação:** esta é a melhor evidência localizada de que o SDK/BSP Allwinner continha níveis DVFS acima de 1.200 MHz. Porém, o próprio FEX mantém `max_freq` em 1.200 MHz e reserva 1.344 MHz a benchmark/demo com radiador. O nível de 1.536 MHz exige 1,50 V, que coincide com o limite absoluto do datasheet; 1,46 V para 1.344 MHz excede a faixa recomendada de até 1,4 V. Esses níveis não serão habilitados no A33PM para operação normal e não são recomendações para a GA36-MB.

## 3B. Discussão Linux sobre OPP 1.104/1.200 MHz e regulador

Uma discussão do kernel Linux de 2017 descreve OPPs de 1.104 e 1.200 MHz a 1,32 V para a placa Sinlinx SinA33. Ela menciona `cpu-supply` associado ao regulador e ajuste de tensão pelo CPUFreq. Também explica que pontos que exigem overvolting foram movidos para DTS específico da placa.

Fonte: https://linux-sunxi.narkive.com/bk9naynl/patch-v4-0-8-add-thermal-throttling-to-allwinner-a33-soc


## 8. GA36-MB — pista independente sobre PMIC (não confirmada para V1.2)

Uma autópsia técnica independente do GA36-MB V1.1, publicada no repositório `madeiragab/darkos-ga36-port`, identifica o PMIC da revisão V1.1 como AXP22x. O documento também caracteriza a placa como A33 legacy sunxi, com kernel 3.4.39 e boot baseado em `script.bin`/boot.img. Isso é uma pista útil para orientar a identificação via software, mas **não comprova que a revisão V1.2 do usuário tenha o mesmo PMIC**, nem que o sistema GoodLuckOS atual use o mesmo kernel/boot stack.

Fontes:
- https://github.com/madeiragab/darkos-ga36-port/blob/main/README.en.md
- https://github.com/madeiragab/darkos-ga36-port/blob/main/reference/autopsy/hardware.en.md

**Plano de identificação sem abrir o console:** procurar nomes de reguladores, nós de alimentação CPU, dispositivos PMIC/I²C/RSB e drivers carregados nos sysfs/procfs e na árvore de dispositivos exportada pelo kernel. Se o PMIC não for exposto por software, registrar como desconhecido. Não inferir AXP22x só pela semelhança de placa/revisão.
