# U-Boot default environment for iMX95 LATU-DCSM SD/MMC boot.
fdtfile=imx95-19x19-latu-dcsm.dtb
console=ttyLP0,115200
loadaddr=0x90400000
fdt_addr=0xa0000000
bootcmd=mmc dev 0; fatload mmc 0:1 ${loadaddr} Image; fatload mmc 0:1 ${fdt_addr} ${fdtfile}; booti ${loadaddr} - ${fdt_addr}
bootargs=console=ttyLP0,115200 earlycon root=/dev/mmcblk0p2 rw rootwait
bootdelay=3
mmcdev=0
emmc_dev=0
emmc_ack=0
