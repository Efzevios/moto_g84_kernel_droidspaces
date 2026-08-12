# Kernel do Moto G84 (Bangkk) com Suporte ao Droidspaces

Este repositório contém os scripts e configurações necessárias para compilar o [SushiKernel](https://github.com/SushiKernel/android_kernel_motorola_bangkk) para o Motorola Moto G84 (bangkk) com suporte para **LXC Containers / Docker / Droidspaces**.

Ele injeta todas as namespaces e cgroups necessários no kernel e corrige erros de compilação e linker (`ld.lld` / `CASS_SCHED`) presentes no código-fonte original ao compilar com uma toolchain LLVM/Clang moderna.

## Conteúdo
- `auto_update_g84_kernel.sh`: O script automatizado em bash que baixa o kernel, baixa o Azure Clang, aplica os patches no código-fonte (corrige os erros `CASS`, `TRACE_INCLUDE_PATH` e VDSO), injeta as namespaces de container necessárias via `scripts/config`, compila usando LLVM, e o reempacota automaticamente em um `boot.img` via Magiskboot (compatibilidade com Cabeçalho v3).
  - **Aviso (Wi-Fi Pentesting):** O script também injeta os drivers para antenas Wi-Fi USB externas da Mediatek (`MT7601U`) e Ralink diretamente no kernel (`=y`) para contornar as validações estritas de ABI e versão de símbolo do Android (`CONFIG_MODVERSIONS`) que bloqueavam o carregamento deles como módulos externos. **Atenção:** Isso quebra o driver proprietário de Wi-Fi interno da Qualcomm. Use este kernel se você planeja usar uma placa Wi-Fi USB externa (para testes de intrusão com `airmon-ng`) e não se importa em perder a capacidade do Wi-Fi interno.
- `kernel.config`: Uma configuração base funcional para o Moto G84.
- `BUG_REPORT.md`: Um relatório detalhado dos erros de compilação encontrados no código-fonte original do kernel e os reparos e adaptações (workarounds) aplicados no script.

## Requisitos
- Ambiente Linux (Ubuntu / Arch / etc).
- Uma imagem `magisk_patched.img` ou `boot.img` extraída da sua ROM atual.
- `magiskboot` (O script tenta extraí-lo automaticamente de um arquivo `Magisk.apk` local caso não seja encontrado).

## Como compilar
1. Coloque sua imagem base `magisk_patched.img` (ou `boot.img` padrão) no caminho definido no script (padrão: `/home/efzevios/lineageos_moto_g84/magisk_patched.img`).
2. Execute o script de compilação:
   ```bash
   chmod +x auto_update_g84_kernel.sh
   ./auto_update_g84_kernel.sh
   ```
3. Assim que for concluído, a imagem final corrigida será enviada para `/home/efzevios/lineageos_moto_g84/droidspaces_magisk_patched.img`.
4. Faça o flash via fastboot ou pelo app do Magisk.
