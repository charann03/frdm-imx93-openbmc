# Settings shared by the FRDM-style NXP BMC machines (frdm-imx91,
# frdm-imx93, frdm-imx95).
#
# Scope: the "frdm" board naming, the derived CONFIG_BASENAME and
# DTB_BASENAME, the frdm wic file, and the settings that must be assigned
# after the BSP machine config (SERIAL_CONSOLES, UBOOT_CONFIG_BASENAME,
# UBOOT_DTB_NAME, WKS_FILE_DEPENDS, MACHINEOVERRIDES). Settings common to
# the evk machines as well live in conf/machine/include/nxp.inc.
#
# Anything that differs per SoC stays in the machine config: the
# KERNEL_DEVICETREE:remove lists, IMAGE_BOOT_FILES, SECO_FIRMWARE_NAME,
# IMX_BOOT_SOC_TARGET, the MACHINEOVERRIDES:append chain, and any
# board-specific extras.
#
# Include this after conf/machine/include/nxp.inc and after the BSP
# machine config, and set KSOC, KBOARD and KPKG before including it since
# CONFIG_BASENAME and DTB_BASENAME are derived from them.

KBOARD = "frdm"

CONFIG_BASENAME = "${KSOC}_${KPKG}_${KBOARD}"
DTB_BASENAME = "${KSOC}-${KPKG}-${KBOARD}"

SERIAL_CONSOLES ?= "115200;ttyLP0"

WKS_FILE = "obmc-phosphor-image.frdm-${KSOC}.wks"
WKS_FILE_DEPENDS += "imx-boot"

UBOOT_CONFIG_BASENAME = "${CONFIG_BASENAME}"
UBOOT_DTB_NAME = "${DTB_BASENAME}-bmc.dtb"

MACHINEOVERRIDES =. "nxp:"

# BMC DTB derived from DTB_BASENAME, for example imx93-11x11-frdm-bmc.dtb
KERNEL_DEVICETREE:append = " freescale/${DTB_BASENAME}-bmc.dtb"

# QSPI mailbox DTB - built and shipped, but NOT booted by default.
KERNEL_DEVICETREE:append = " freescale/${DTB_BASENAME}-mailbox-mock.dtb"
