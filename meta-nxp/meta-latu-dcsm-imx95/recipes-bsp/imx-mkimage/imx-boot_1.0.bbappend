# Copyright 2026 NXP
#
# Toggle between LATU custom NXP-internal sources and upstream github defaults.
# Set LATU_USE_CUSTOM_SRC in local.conf: "1" = custom (default), "0" = upstream.

LATU_USE_CUSTOM_SRC ?= "1"

# Always use GitHub upstream source.
# When LATU_USE_CUSTOM_SRC=1, LATU-specific patches are applied on top.
IMX_MKIMAGE_SRC = "git://github.com/nxp-imx/imx-mkimage.git;protocol=https"
SRCBRANCH = "lf-6.18.37_2.1.0"
# Scoped to this machine: a bare SRCREV in a %.bbappend applies to every
# machine built from a build dir that includes this layer, which would
# silently pin their sources to this board's commit.
SRCREV:latu-dcsm-imx95 = "b1f801d30cf30a5d8b8dff36f8e1acafa242d53f"

MKIMAGE_EXTRA_ARGS:append:latu-dcsm-imx95 = "${@ ' QSPI_HEADER=./scripts/fspi_header_MX66U1G45G' if d.getVar('LATU_USE_CUSTOM_SRC') == '1' else ' QSPI_HEADER=./scripts/fspi_header_133'}"

# IMXBOOT_TARGETS = "flash_a55_flexspi flash_a55" produces 4 binaries:
#   sd+flash_a55          -> SD/eMMC WIC binary  (keep)
#   sd+flash_a55_flexspi  -> cross-product        (prune)
#   fspi+flash_a55_flexspi -> NOR binary           (keep)
#   fspi+flash_a55        -> fallback for WIC if sd config absent
do_deploy:append:latu-dcsm-imx95() {
    SD_BIN="${DEPLOYDIR}/imx-boot${BOOT_VARIANT}-${MACHINE}-sd.bin-flash_a55"
    FSPI_SD_BIN="${DEPLOYDIR}/imx-boot${BOOT_VARIANT}-${MACHINE}-fspi.bin-flash_a55"

    rm -f "${DEPLOYDIR}/imx-boot${BOOT_VARIANT}-${MACHINE}-sd.bin-flash_a55_flexspi"

    if [ -f "${SD_BIN}" ]; then
        rm -f "${FSPI_SD_BIN}"
        ln -sf "imx-boot${BOOT_VARIANT}-${MACHINE}-sd.bin-flash_a55" \
               "${DEPLOYDIR}/imx-boot"
    elif [ -f "${FSPI_SD_BIN}" ]; then
        bbwarn "latu-dcsm-imx95: sd config absent; using fspi+flash_a55 for WIC"
        ln -sf "imx-boot${BOOT_VARIANT}-${MACHINE}-fspi.bin-flash_a55" \
               "${DEPLOYDIR}/imx-boot"
    else
        bbwarn "latu-dcsm-imx95: no suitable SD boot binary found for imx-boot"
    fi
}

# The DC-SCM patch series lives in the shared meta-nxp root layer so that both
# latu-dcsm-imx95 and evk-imx943-am can apply it (the series is cumulative and
# covers both boards). Prepend it so BitBake finds these patches before the
# base layer's files/.
FILESEXTRAPATHS:prepend := "${THISDIR}/../../../recipes-bsp/imx-mkimage/files:"

# 0001-0005 of the original series were dropped when this layer moved to
# imx-mkimage lf-6.18.37_2.1.0: that branch already carries the fast-hash
# block, the XSPI FCB copy image, the i.MX94 A0/A1 handler, the capsule
# firmware version and OEI enabled by default, so they no longer apply.
SRC_URI:append = "${@' \
    file://0006-LF-18073-iMX94-Add-flash_all_no_m33s-target.patch \
    file://0007-imx95-defautl-yaml.patch \
    file://0008-Add-fcb.yaml-changes-for-LATU_DCSM.patch \
    file://0009-Add-iMX943-deafult-Yaml.patch \
    file://0010-Changes-for-AntMicro-board.patch \
    file://0011-Adds-fspi-header-file-for-LATU-Nor-flash.patch \
    file://0012-Adds-fspi-header-file-for-AntMicro-Nor-flash.patch \
    file://0013-Fix-iMX943-fspi-header.patch \
    file://0014-Fix-LATU-iMX95-fspi-header.patch' if d.getVar('LATU_USE_CUSTOM_SRC') == '1' else ''}"
