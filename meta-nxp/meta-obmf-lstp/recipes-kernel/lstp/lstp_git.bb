SUMMARY = "NVIDIA Low Speed Transport Protocol kernel module"
DESCRIPTION = "NVIDIA LSTP out-of-tree Linux kernel module"
HOMEPAGE = "https://github.com/NVIDIA/lstp_module"

LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-2.0-only;md5=801f80980d171dd6425610833a22dbe6"

SRC_URI = "git://github.com/NVIDIA/lstp_module.git;protocol=https;branch=main"

SRCREV = "a91dee07c285a22139f17533049b2924c1fbf045"

PV = "1.0+git${SRCPV}"

inherit module

do_compile() {
    oe_runmake \
        KDIR="${STAGING_KERNEL_DIR}" \
        ARCH="${ARCH}" \
        CROSS_COMPILE="${TARGET_PREFIX}" \
        CC="${KERNEL_CC}" \
        build
}

do_install() {
    install -d ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/extra

    install -m 0644 \
        ${S}/build/lstp.ko \
        ${D}${nonarch_base_libdir}/modules/${KERNEL_VERSION}/extra/lstp.ko
}

KERNEL_MODULE_AUTOLOAD += "lstp"
