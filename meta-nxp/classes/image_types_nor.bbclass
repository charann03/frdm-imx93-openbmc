# image_types_nor.bbclass
#
# Defines a custom "norflash" image type that produces a single flat binary
# suitable for writing directly to a SPI NOR flash device, analogous to the
# WIC image used for SD/eMMC.
#
# The output file is:
#   <image>-<machine>.norflash
#
# Write to NOR flash:
#   dd if=<image>-<machine>.norflash of=/dev/mtd0 bs=4096
#
# Or via U-Boot over TFTP:
#   tftp 0x80000000 <image>-<machine>.norflash
#   sf probe
#   sf erase 0 <NOR_FLASH_SIZE>
#   sf write 0x80000000 0 ${filesize}
#
# Shared by every NOR-boot NXP machine. The layout is data supplied by the
# machine config; nothing here is SoC-specific. Two layouts are supported:
#
#   1. Single DTB (the default). The machine sets NOR_OFFSET_DTB and
#      optionally NOR_DTB_NAME, which defaults to UBOOT_DTB_NAME.
#
#   2. Several DTB slots, selected at runtime by U-Boot via its dtb_sel
#      environment variable. The machine sets NOR_DTB_SLOTS to the list of
#      slot indices, for example "0 1 2 3", and then NOR_OFFSET_DTB_<n> and
#      NOR_DTB_<n>_NAME for each index, plus NOR_DTB_SLOT_SIZE.
#
# Variables read from the machine config:
#
#   NOR_FLASH_SIZE        total size of the layout to emit
#   NOR_OFFSET_BOOT       offset of the imx-boot container
#   NOR_OFFSET_KERNEL     offset of the kernel image
#   NOR_OFFSET_ROOTFS     offset of the JFFS2 rootfs
#   NOR_OFFSET_DTB        offset of the DTB            (single-DTB layout)
#   NOR_DTB_NAME          DTB file name                (single-DTB layout)
#   NOR_DTB_SLOTS         slot index list, empty for the single-DTB layout
#   NOR_OFFSET_DTB_<n>    offset of DTB slot <n>       (slot layout)
#   NOR_DTB_<n>_NAME      DTB file name for slot <n>   (slot layout)
#   NOR_DTB_SLOT_SIZE     size of one DTB slot, enforced when set
#   NOR_BOOT_BIN          full path to the boot container
#   NOR_KERNEL_IMAGETYPE  kernel image file name, for example Image.gz
#
# Offsets and sizes accept hex ("0x1000") or decimal. The defaults below
# are only a fallback; every machine config sets the layout explicitly.

NOR_FLASH_SIZE    ?= "0x04000000"
NOR_OFFSET_BOOT   ?= "0x00000000"
NOR_OFFSET_KERNEL ?= "0x00400000"
NOR_OFFSET_DTB    ?= "0x00C00000"
NOR_OFFSET_ROOTFS ?= "0x00D00000"

# Empty means the single-DTB layout. Set to a list of indices, for example
# "0 1 2 3", to use the multi-slot layout.
NOR_DTB_SLOTS ?= ""

# Only enforced when set. The single-DTB layout leaves it empty, since there
# the DTB simply has to fit between its own offset and the rootfs.
NOR_DTB_SLOT_SIZE ?= ""

# DTB file name for the single-DTB layout.
NOR_DTB_NAME ?= "${UBOOT_DTB_NAME}"

NOR_BOOT_BIN         ?= "${DEPLOY_DIR_IMAGE}/imx-boot"
NOR_KERNEL_IMAGETYPE ?= "${KERNEL_IMAGETYPE}"

# Flatten the DTB layout into a single "offset:name offset:name ..." list so
# the shell below has one code path for both layouts. The single-DTB layout
# yields exactly one entry.
NOR_DTB_MAP = "${@' '.join(['%s:%s' % (d.getVar('NOR_OFFSET_DTB_%s' % i) or '', d.getVar('NOR_DTB_%s_NAME' % i) or '') for i in (d.getVar('NOR_DTB_SLOTS') or '').split()]) or '%s:%s' % (d.getVar('NOR_OFFSET_DTB') or '', d.getVar('NOR_DTB_NAME') or '')}"

# The norflash image type requires jffs2 to be built first
IMAGE_TYPEDEP:norflash = "jffs2"

do_image_norflash[depends] += " \
    imx-boot:do_deploy \
    virtual/kernel:do_deploy \
"

IMAGE_CMD:norflash() {
    local outfile="${IMGDEPLOYDIR}/${IMAGE_NAME}.norflash"

    # Helper: convert a hex string (0xABCD) or a decimal string to decimal
    hex2dec() {
        printf "%d" "$1"
    }

    local flash_size_dec=$(hex2dec "${NOR_FLASH_SIZE}")
    local off_boot_dec=$(hex2dec "${NOR_OFFSET_BOOT}")
    local off_kernel_dec=$(hex2dec "${NOR_OFFSET_KERNEL}")
    local off_rootfs_dec=$(hex2dec "${NOR_OFFSET_ROOTFS}")

    local slot_size_dec=0
    if [ -n "${NOR_DTB_SLOT_SIZE}" ]; then
        slot_size_dec=$(hex2dec "${NOR_DTB_SLOT_SIZE}")
    fi

    local boot_bin="${NOR_BOOT_BIN}"
    local kernel_img="${DEPLOY_DIR_IMAGE}/${NOR_KERNEL_IMAGETYPE}"
    local rootfs_jffs2="${IMGDEPLOYDIR}/${IMAGE_NAME}.jffs2"

    bbnote "norflash: creating flat NOR image: ${outfile}"
    bbnote "  flash size : ${NOR_FLASH_SIZE}"
    bbnote "  boot  src  : ${boot_bin}     -> offset ${NOR_OFFSET_BOOT}"
    bbnote "  kernel src : ${kernel_img}   -> offset ${NOR_OFFSET_KERNEL}"
    bbnote "  rootfs src : ${rootfs_jffs2} -> offset ${NOR_OFFSET_ROOTFS}"

    # Validate the non-DTB inputs
    if [ ! -f "${boot_bin}" ]; then
        bbfatal "norflash: imx-boot (flash.bin) not found at ${boot_bin}"
    fi
    if [ ! -f "${kernel_img}" ]; then
        bbfatal "norflash: kernel image not found at ${kernel_img} (NOR_KERNEL_IMAGETYPE=${NOR_KERNEL_IMAGETYPE})"
    fi
    if [ ! -f "${rootfs_jffs2}" ]; then
        bbfatal "norflash: rootfs jffs2 not found at ${rootfs_jffs2}"
    fi

    # Validate the DTB layout and locate the start and end of the DTB
    # region. NOR_DTB_MAP holds one "offset:name" entry per DTB, so the
    # single-DTB and multi-slot layouts share this code.
    local dtb_first_off_dec=""
    local dtb_region_end_dec=0
    local slot=0
    for entry in ${NOR_DTB_MAP}; do
        local dtb_off="${entry%%:*}"
        local dtb_name="${entry#*:}"

        if [ -z "${dtb_off}" ] || [ -z "${dtb_name}" ]; then
            bbfatal "norflash: DTB slot ${slot} is incompletely described (offset='${dtb_off}' name='${dtb_name}'); check NOR_OFFSET_DTB* and NOR_DTB_*_NAME in the machine config"
        fi

        local dtb_file="${DEPLOY_DIR_IMAGE}/${dtb_name}"
        if [ ! -f "${dtb_file}" ]; then
            bbfatal "norflash: DTB not found at ${dtb_file} (slot ${slot}, name ${dtb_name})"
        fi

        local dtb_off_dec=$(hex2dec "${dtb_off}")
        local dtb_size=$(stat -c%s "${dtb_file}")
        bbnote "  dtb slot ${slot} : ${dtb_file} -> offset ${dtb_off} (${dtb_size}B)"

        # A slotted layout reserves a fixed window per DTB; the DTB must fit.
        if [ "${slot_size_dec}" -gt 0 ] && [ "${dtb_size}" -gt "${slot_size_dec}" ]; then
            bbfatal "norflash: DTB slot ${slot} (${dtb_size} bytes) exceeds slot size (${NOR_DTB_SLOT_SIZE})"
        fi

        if [ -z "${dtb_first_off_dec}" ] || [ "${dtb_off_dec}" -lt "${dtb_first_off_dec}" ]; then
            dtb_first_off_dec="${dtb_off_dec}"
        fi

        # End of this DTB: the reserved slot window when there is one,
        # otherwise just the bytes the DTB itself occupies.
        local this_end_dec
        if [ "${slot_size_dec}" -gt 0 ]; then
            this_end_dec=$(expr "${dtb_off_dec}" + "${slot_size_dec}")
        else
            this_end_dec=$(expr "${dtb_off_dec}" + "${dtb_size}")
        fi
        if [ "${this_end_dec}" -gt "${dtb_region_end_dec}" ]; then
            dtb_region_end_dec="${this_end_dec}"
        fi

        slot=$(expr "${slot}" + 1)
    done

    local boot_size=$(stat -c%s "${boot_bin}")
    local kernel_size=$(stat -c%s "${kernel_img}")
    local rootfs_size=$(stat -c%s "${rootfs_jffs2}")

    bbnote "norflash: boot=${boot_size}B kernel=${kernel_size}B rootfs=${rootfs_size}B"

    # Verify nothing overflows the partition that follows it
    if [ $(expr "${off_boot_dec}" + "${boot_size}") -gt "${off_kernel_dec}" ]; then
        bbfatal "norflash: flash.bin (${boot_size} bytes) overflows into kernel partition at ${NOR_OFFSET_KERNEL}"
    fi
    if [ $(expr "${off_kernel_dec}" + "${kernel_size}") -gt "${dtb_first_off_dec}" ]; then
        bbfatal "norflash: kernel (${kernel_size} bytes) overflows into DTB partition at ${dtb_first_off_dec}"
    fi
    if [ "${dtb_region_end_dec}" -gt "${off_rootfs_dec}" ]; then
        bbfatal "norflash: DTB region ends at ${dtb_region_end_dec} and overflows into rootfs partition at ${NOR_OFFSET_ROOTFS}"
    fi
    if [ $(expr "${off_rootfs_dec}" + "${rootfs_size}") -gt "${flash_size_dec}" ]; then
        bbfatal "norflash: rootfs (${rootfs_size} bytes) overflows NOR flash end (size=${NOR_FLASH_SIZE})"
    fi

    # Create a 0xFF-filled image matching NOR erased state.
    # 0xFF-filled regions: un-programmed NOR reads as 0xFF, which is
    # required so JFFS2 cleanmarker scanning of blank areas works correctly.
    python3 -c "
import sys
size = ${flash_size_dec}
sys.stdout.buffer.write(b'\\xff' * size)
" > "${outfile}"

    # Overlay flash.bin at boot offset
    dd if="${boot_bin}" of="${outfile}" bs=1 seek="${off_boot_dec}" conv=notrunc

    # Overlay kernel image at kernel offset
    dd if="${kernel_img}" of="${outfile}" bs=1 seek="${off_kernel_dec}" conv=notrunc

    # Overlay each DTB at its offset
    for entry in ${NOR_DTB_MAP}; do
        local dtb_off_dec=$(hex2dec "${entry%%:*}")
        local dtb_file="${DEPLOY_DIR_IMAGE}/${entry#*:}"
        dd if="${dtb_file}" of="${outfile}" bs=1 seek="${dtb_off_dec}" conv=notrunc
    done

    # Overlay JFFS2 rootfs at rootfs offset
    dd if="${rootfs_jffs2}" of="${outfile}" bs=1 seek="${off_rootfs_dec}" conv=notrunc

    bbnote "norflash: image created: $(stat -c%s ${outfile}) bytes"

    # Create a convenience symlink without the timestamp
    local link="${IMGDEPLOYDIR}/${IMAGE_LINK_NAME}.norflash"
    ln -sf "${IMAGE_NAME}.norflash" "${link}"
}

# Register the type with the image infrastructure
IMAGE_TYPES += "norflash"
