SUMMARY = "i.MX System Manager Firmware"
DESCRIPTION = "\
The System Manager (SM) is a firmware that runs on a Cortex-M processor on \
many NXP i.MX processors. The Cortex-M is the boot core, runs the boot ROM \
which loads the SM (and other boot code), and then branches to the SM. The \
SM then configures some aspects of the hardware such as isolation mechanisms \
and then starts other cores in the system. After starting these cores, it \
enters a service mode where it provides access to clocking, power, sensor, \
and pin control via a client RPC API based on ARM's System Control and \
Management Interface (SCMI)."
LICENSE = "BSD-3-Clause"
LIC_FILES_CHKSUM = "file://LICENSE.txt;md5=f2a70813bc08547f509361c08b718861"

SRC_URI = "${IMX_SYSTEM_MANAGER_SRC};branch=${SRCBRANCH}"
IMX_SYSTEM_MANAGER_SRC ?= "git://github.com/nxp-imx/imx-sm.git;protocol=https"
SRCBRANCH = "master"
# Tag lf-6.18.37-2.1.0, matching the imx-mkimage lf-6.18.37_2.1.0 branch this
# layer pins, and the imx-oei revision pinned alongside it. The OEI, System
# Manager and mkimage container format have to come from the same BSP release
# or mkimage rejects the inputs.
SRCREV = "eec232878ab7dd460f5a8f3767d39dc7e9412efa"

require imx-system-manager.inc

PACKAGECONFIG ??= "m2"
