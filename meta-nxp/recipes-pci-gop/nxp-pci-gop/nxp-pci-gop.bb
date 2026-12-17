SUMMARY = "NXP PCI GOP scripts and firmware"
DESCRIPTION = "Install PCI configuration scripts and Option ROM firmware"
LICENSE = "CLOSED"

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI = " \
    file://pci_cfg.sh \
    file://check_setup.sh \
    file://non-nxp-vid/OptionRom.rom \
    file://non-nxp-vid/OptionRom_pcie_kvm.rom \
    file://nxp-vid/OptionRom.rom \
    file://nxp-vid/OptionRom_pcie_kvm.rom \
"

S = "${UNPACKDIR}"

do_install() {

    install -d ${D}${bindir}
    install -m 0755 ${UNPACKDIR}/pci_cfg.sh ${D}${bindir}/
    install -m 0755 ${UNPACKDIR}/check_setup.sh ${D}${bindir}/

    install -d ${D}${sysconfdir}/kvm/non-nxp-vid
    install -m 0644 ${UNPACKDIR}/non-nxp-vid/OptionRom.rom ${D}${sysconfdir}/kvm/non-nxp-vid/
    install -m 0644 ${UNPACKDIR}/non-nxp-vid/OptionRom_pcie_kvm.rom ${D}${sysconfdir}/kvm/non-nxp-vid/

    install -d ${D}${sysconfdir}/kvm/nxp-vid
    install -m 0644 ${UNPACKDIR}/nxp-vid/OptionRom.rom ${D}${sysconfdir}/kvm/nxp-vid/
    install -m 0644 ${UNPACKDIR}/nxp-vid/OptionRom_pcie_kvm.rom ${D}${sysconfdir}/kvm/nxp-vid/
}

FILES:${PN} += " \
    ${bindir}/pci_cfg.sh \
    ${bindir}/check_setup.sh \
    ${sysconfdir}/kvm/non-nxp-vid/OptionRom.rom \
    ${sysconfdir}/kvm/non-nxp-vid/OptionRom_pcie_kvm.rom \
    ${sysconfdir}/kvm/nxp-vid/OptionRom.rom \
    ${sysconfdir}/kvm/nxp-vid/OptionRom_pcie_kvm.rom \
"

RDEPENDS:${PN} += "libdrm"
