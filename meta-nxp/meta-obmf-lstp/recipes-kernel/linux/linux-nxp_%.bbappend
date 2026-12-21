FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI += " \
    file://0001-arm64-dts-imx93-Add-NVIDIA-LSTP-I2C-sensors.patch \
    file://lstp.scc \
"
