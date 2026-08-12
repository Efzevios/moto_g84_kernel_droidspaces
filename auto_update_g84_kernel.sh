#!/bin/bash
set -e

# ==========================================
# Script Contínuo de Compilação do Kernel (Moto G84 / LineageOS)
# Adiciona suporte ao Droidspaces/Namespaces automaticamente
# ==========================================

WORKDIR="/home/efzevios/g84_kernel_build"
KERNEL_DIR="$WORKDIR/android_kernel_motorola_bangkk"
CLANG_DIR="$WORKDIR/proton-clang"
MAGISKBOOT_DIR="$WORKDIR/magiskboot"

# Arquivo boot.img base que será injetado com o novo kernel (pode ser o já patcheado com magisk)
BASE_BOOT_IMG="/home/efzevios/lineageos_moto_g84/magisk_patched.img"
OUTPUT_BOOT_IMG="/home/efzevios/lineageos_moto_g84/droidspaces_magisk_patched.img"

echo "============================================="
echo " Atualizando repositórios e ferramentas..."
echo "============================================="
mkdir -p "$WORKDIR"
cd "$WORKDIR"

# 1. Atualizar ou Baixar Azure Clang
if [ ! -d "$CLANG_DIR" ]; then
    git clone --depth=1 https://github.com/Panchajanya1999/azure-clang.git "$CLANG_DIR"
else
    echo "Atualizando Azure Clang..."
    cd "$CLANG_DIR" && git pull && cd ..
fi

# 2. Atualizar ou Baixar Source do Kernel
if [ ! -d "$KERNEL_DIR" ]; then
    git clone --depth=1 -b lineage-23-2 https://github.com/SushiKernel/android_kernel_motorola_bangkk.git "$KERNEL_DIR"
else
    echo "Atualizando Código-fonte do Kernel da LineageOS..."
    cd "$KERNEL_DIR"
    git fetch origin lineage-23-2
    git reset --hard origin/lineage-23-2
    cd ..
fi

# 3. Extrair o Magiskboot (para injetar o kernel no boot.img)
if [ ! -x "$MAGISKBOOT_DIR/magiskboot" ]; then
    mkdir -p "$MAGISKBOOT_DIR"
    cd "$MAGISKBOOT_DIR"
    echo "Extraindo magiskboot do Magisk.apk local..."
    unzip -j /home/efzevios/Magisk.apk "lib/x86_64/libmagiskboot.so" -d .
    mv libmagiskboot.so magiskboot
    chmod +x magiskboot
    cd ..
fi

echo "============================================="
echo " Configurando e Compilando o Kernel..."
echo "============================================="
cd "$KERNEL_DIR"

# Limpar a árvore (caso tenha dado erro antes)
make ARCH=arm64 mrproper

# Usar a config base extraída anteriormente (ou o defconfig padrão se preferir)
cp /home/efzevios/kernel.config .config

# Injetar as configurações obrigatórias para Namespaces/LXC/Docker
echo "Ativando suporte a Namespaces no Kernel..."
scripts/config --enable CONFIG_NAMESPACES
scripts/config --enable CONFIG_PID_NS
scripts/config --enable CONFIG_IPC_NS
scripts/config --enable CONFIG_UTS_NS
scripts/config --enable CONFIG_USER_NS
scripts/config --enable CONFIG_NET_NS
scripts/config --enable CONFIG_SYSVIPC
scripts/config --enable CONFIG_CGROUPS
scripts/config --enable CONFIG_DEVTMPFS
scripts/config --enable CONFIG_DEVTMPFS_MOUNT
scripts/config --enable CONFIG_VETH
scripts/config --enable CONFIG_BRIDGE
scripts/config --enable CONFIG_OVERLAY_FS
scripts/config --enable CONFIG_BUILD_ARM64_DT_OVERLAY

# Desabilitar KernelSU (o usuário já usa Magisk e o KSU está quebrado na árvore)
scripts/config --disable CONFIG_KSU
scripts/config --disable CONFIG_RKSU

# Ativar suporte a Wi-Fi externo embutido no Kernel (Isso quebra o Wi-Fi interno Qualcomm)
echo "Ativando drivers de Antenas USB Externas..."
scripts/config --enable CONFIG_CFG80211_WEXT
scripts/config --enable CONFIG_MAC80211
scripts/config --enable CONFIG_MAC80211_MESH
scripts/config --disable CONFIG_MAC80211_RC_MINSTREL_HT
scripts/config --disable CONFIG_MAC80211_RC_MINSTREL_VHT
scripts/config --enable CONFIG_WLAN_VENDOR_RALINK
scripts/config --enable CONFIG_RT2X00
scripts/config --enable CONFIG_RT2800USB
scripts/config --enable CONFIG_WLAN_VENDOR_MEDIATEK
scripts/config --enable CONFIG_MT7601U

# Forçar componentes faltantes a serem compilados (corrigir linker errors)
scripts/config --enable CONFIG_SND_SOC_AW87XXX
scripts/config --disable CONFIG_COMPAT_VDSO

# Aplicar configuração
export PATH="$CLANG_DIR/bin:$PATH"
make ARCH=arm64 CC=clang LD=ld.lld CROSS_COMPILE=aarch64-linux-gnu- olddefconfig

# Corrigir bug do compilador Clang com caminhos relativos (TRACE_INCLUDE_PATH)
sed -i 's|#define TRACE_INCLUDE_PATH \.|#define TRACE_INCLUDE_PATH ../../kernel/sched/walt|g' kernel/sched/walt/trace.h
sed -i 's|#define TRACE_INCLUDE_PATH \.|#define TRACE_INCLUDE_PATH ../../techpack/datarmnet/core|g' techpack/datarmnet/core/dfc.h || true
sed -i 's|#define TRACE_INCLUDE_PATH \.|#define TRACE_INCLUDE_PATH ../../techpack/datarmnet/core|g' techpack/datarmnet/core/rmnet_trace.h || true
sed -i 's|#define TRACE_INCLUDE_PATH \.|#define TRACE_INCLUDE_PATH ../../techpack/datarmnet/core|g' techpack/datarmnet/core/wda.h || true

# Corrigir CASS undefined reference
sed -i 's/new_cpu = cass_best_cpu/new_cpu = prev_cpu; \/\/ cass_best_cpu/g' kernel/sched/walt/qc_vas.c || true

# Compilar in-tree
echo "Iniciando compilação (isso vai demorar alguns minutos)..."
export PATH="$CLANG_DIR/bin:$PATH"
make -j$(nproc) ARCH=arm64 \
    CC=clang \
    LD=ld.lld \
    AR=llvm-ar \
    NM=llvm-nm \
    OBJCOPY=llvm-objcopy \
    OBJDUMP=llvm-objdump \
    STRIP=llvm-strip \
    CROSS_COMPILE="aarch64-linux-gnu-" \
    CROSS_COMPILE_ARM32="arm-linux-gnueabi-"

COMPILED_KERNEL="$KERNEL_DIR/arch/arm64/boot/Image.gz"
if [ ! -f "$COMPILED_KERNEL" ]; then
    # Ocasionalmente compila como "Image" sem .gz dependendo do config
    COMPILED_KERNEL="$KERNEL_DIR/arch/arm64/boot/Image"
fi

if [ ! -f "$COMPILED_KERNEL" ]; then
    echo "ERRO: O Kernel não foi compilado com sucesso. Arquivo Image não encontrado."
    exit 1
fi

echo "============================================="
echo " Empacotando o novo Kernel no boot.img..."
echo "============================================="
cd "$MAGISKBOOT_DIR"

if [ ! -f "$BASE_BOOT_IMG" ]; then
    echo "ERRO: O arquivo base $BASE_BOOT_IMG nao foi encontrado."
    echo "Por favor, coloque seu magisk_patched.img (ou boot.img) no caminho indicado."
    exit 1
fi

# Desempacotar boot.img original
./magiskboot unpack "$BASE_BOOT_IMG"

# Substituir o kernel antigo pelo novo compilado
cp "$COMPILED_KERNEL" kernel

# Reempacotar
./magiskboot repack "$BASE_BOOT_IMG" "$OUTPUT_BOOT_IMG"

# Limpeza
./magiskboot cleanup

echo "============================================="
echo " SUCESSO! O novo Kernel com suporte ao Droidspaces está pronto!"
echo " Arquivo final: $OUTPUT_BOOT_IMG"
echo " Agora basta transferir para o celular e flashar via fastboot ou Magisk."
echo "============================================="
