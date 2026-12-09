# Diagnóstico do vazamento CMA do Lima

Esta pasta contém ferramentas de diagnóstico. Elas não fazem parte da compilação
do Control Center e não alteram o kernel.

## 1. Snapshot somente leitura

Copie a pasta `diagnostics` para o cartão de teste e execute no console como root:

```sh
sh diagnostics/cma-lima-snapshot.sh 00-fresh-boot
```

Faça uma captura depois de uma sessão gráfica comum usando Lima:

```sh
sh diagnostics/cma-lima-snapshot.sh 01-after-lima-session
```

Quando o pacote ARM r6p2 estiver instalado no cartão de teste, faça uma única
sessão pelo fluxo normal `glos-gpu run mali ...`, espere o retorno automático
ao Lima e capture:

```sh
sh diagnostics/cma-lima-snapshot.sh 02-after-r6p2-return
```

Depois de 5 a 10 ciclos, capture novamente:

```sh
sh diagnostics/cma-lima-snapshot.sh 03-after-10-cycles
```

Os arquivos são gravados em `/home/player/cma-lima-diagnostics/`.

**Segurança:** o script é somente leitura. Não executa unbind/bind, não carrega
módulos, não limpa caches e não altera parâmetros do kernel. Faça qualquer
experimento de troca de driver somente em um cartão de teste, nunca no cartão
original ou no cartão de uso diário.

## 2. O que comparar

- `CmaFree` e `CmaTotal` em `/proc/meminfo`.
- Blocos livres da zona CMA em `/proc/pagetypeinfo`.
- Nós DRM e processos que ainda mantêm `/dev/dri/*` ou `/dev/mali*` abertos.
- Driver ligado ao dispositivo `1c40000.gpu`.
- Logs `lima-vm-debug`, caso o patch de instrumentação tenha sido aplicado.

O relato do repositório ARM descreve uma perda de 17 páginas por ciclo:
um diretório de páginas de 4 KiB mais dois blocos de tabela de 32 KiB,
totalizando 68 KiB. A comparação deve ser feita com o launcher parado e com
as mesmas condições em cada captura; a memória livre geral não substitui
`CmaFree`.

## 3. Instrumentação temporária do kernel

`0001-lima-vm-lifetime-trace.patch` é um patch de depuração para Linux 7.2.9.
Ele registra criação/encerramento de VMs Lima, alocação/liberação dos blocos
de tabela e callbacks DRM open/postclose. Não corrige o vazamento e não deve
ser mantido na versão final.

Interpretação:

- **open/create sem post-close/release:** investigar descritor DRM ou referência
  que mantém a VM viva.
- **post-close sem release:** investigar contagem de referências da VM.
- **release e frees aparecem, mas CmaFree não recupera:** investigar o caminho
  DMA/CMA do dispositivo Allwinner e a sequência de unbind/rebind.
- **release não lista os mesmos blocos alocados:** investigar o caminho de
  erro ou a contabilização das tabelas.

Não aplicar uma correção de liberação adicional em `lima_vm_bo_del()` sem
essa evidência: as tabelas vazias podem ser mantidas intencionalmente durante
a vida da VM e são liberadas por `lima_vm_release()`.
