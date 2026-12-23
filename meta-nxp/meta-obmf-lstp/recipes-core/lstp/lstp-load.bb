SUMMARY = "Load LSTP kernel driver after system boot"
DESCRIPTION = "Loads the LSTP kernel module after the system has initialized"
LICENSE = "CLOSED"

inherit systemd

SRC_URI = "file://lstp-load.service"

S = "${UNPACKDIR}"

SYSTEMD_SERVICE:${PN} = "lstp-load.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"

do_install() {
    install -d ${D}${systemd_system_unitdir}

    install -m 0644 ${UNPACKDIR}/lstp-load.service \
        ${D}${systemd_system_unitdir}/lstp-load.service
}

FILES:${PN} += "${systemd_system_unitdir}/lstp-load.service"
