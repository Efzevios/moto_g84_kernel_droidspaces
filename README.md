# Moto G84 5G (bangkk) - Droidspaces Kernel Auto-Patcher

Este projeto fornece um script automatizado (`auto_update_g84_kernel.sh`) projetado para clonar, corrigir e compilar o Kernel do **Moto G84 5G (bangkk)** rodando LineageOS, com o objetivo principal de adicionar suporte nativo às funcionalidades isoladas exigidas pelo **Droidspaces** (namespaces IPC, PID, etc.).

## O que o script faz?

1. **Clonagem e Atualização:** Clona o código-fonte do Kernel (`lineage-23-2` - SushiKernel) e o compilador `proton-clang`. Se já existir, sincroniza as últimas atualizações.
2. **Ambiente de Compilação Híbrido:** Utiliza o `proton-clang` para o Kernel cruzado (`aarch64`), mas preserva as ferramentas padrão GNU (`gcc/g++`) do sistema Host (Debian) para os binários de apoio do kernel (evitando o famoso erro do `libc.so.6`).
3. **Injeção de Configurações:** Ativa programaticamente no Kernel as chaves de Namespace necessárias para o Droidspaces (`CONFIG_DEVTMPFS`, `CONFIG_VETH`, `CONFIG_BRIDGE`, `CONFIG_OVERLAY_FS`, etc.).
4. **Correção de Bugs do Código Fonte (Patching Automático):**
    - Desativa o **KernelSU** quebrado embutido no código fonte (que exige Linux 5.8+, mas o aparelho roda 5.4).
    - Força a chave `CONFIG_BUILD_ARM64_DT_OVERLAY` para resolver peculiaridades na compilação de arquivos `.dtbo` da Motorola.
    - Conserta os erros de caminho relativo (`TRACE_INCLUDE_PATH`) que quebram o compilador Clang no escalonador **WALT** e nos módulos de rede/câmera da Qualcomm (`techpack`).
    - Resolve os *Linker Errors* ativando o driver de áudio `AW87XXX` nativamente e injetando a flag `CONFIG_SCHED_CASS`.
5. **Extração do Magisk:** Extrai localmente a ferramenta `magiskboot` diretamente do seu `Magisk.apk` local sem precisar baixar binários externos da internet.
6. **Empacotamento:** Desmonta a imagem original de boot, injeta o novo Kernel compilado e gera um novo arquivo final `droidspaces_magisk_patched.img`.

## Como usar

### Pré-requisitos
- Um ambiente Linux (Debian/Ubuntu) configurado com as ferramentas básicas de compilação:
  `sudo apt install git build-essential bc curl bison flex libssl-dev libelf-dev zstd`
- O arquivo `Magisk.apk` e a imagem de boot original (ex: `magisk_patched.img` ou `boot.img`) nas pastas especificadas dentro do script.

### Executando
Basta dar permissão de execução e rodar:

```bash
chmod +x auto_update_g84_kernel.sh
./auto_update_g84_kernel.sh
```

Aguarde o processo finalizar. A primeira execução irá baixar o código-fonte completo do Kernel (pode levar alguns minutos). Nas execuções seguintes, o script irá apenas baixar as atualizações incrementais e recompilar.

### Arquivo Final
Se a compilação for bem-sucedida, você receberá a imagem final pronta para ser aplicada (ex: `droidspaces_magisk_patched.img`). Basta iniciar o celular em modo *bootloader* (Fastboot) e flashar:

```bash
fastboot flash boot droidspaces_magisk_patched.img
fastboot reboot
```

## Créditos
Projeto criado para automatizar e blindar a compilação de Kernel Customizado no Moto G84, garantindo o funcionamento contínuo do ecossistema de containers **Droidspaces**.
