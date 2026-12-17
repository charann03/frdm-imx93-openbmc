SUMMARY = "Precompiled Node.js native binary"
DESCRIPTION = "Installs precompiled Node.js for the OpenBMC build host"
HOMEPAGE = "https://nodejs.org/"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=b195f4ea4368177a2fd84b879f09cba8"

PV = "22.23.4"

SRC_URI = "https://nodejs.org/dist/v${PV}/node-v${PV}-linux-x64.tar.xz"
SRC_URI[sha256sum] = "1805bcd35e6815559bd2eb97db438d3fdb0eb3a5e6a977b7c1badca76337e9ce"

S = "${UNPACKDIR}/node-v${PV}-linux-x64"

inherit native

prefix = "/usr"
exec_prefix = "/usr"
bindir = "${prefix}/bin"
libdir = "${prefix}/lib"

do_install() {
    install -d ${D}${bindir}
    install -d ${D}${libdir}/node_modules

    install -m 0755 ${S}/bin/node ${D}${bindir}/node

    cp -a ${S}/lib/node_modules/npm ${D}${libdir}/node_modules/

    ln -sf ../lib/node_modules/npm/bin/npm-cli.js ${D}${bindir}/npm
    ln -sf ../lib/node_modules/npm/bin/npx-cli.js ${D}${bindir}/npx
}

SYSROOT_DIRS += "${libdir}/node_modules"
