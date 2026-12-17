#!/bin/sh

# SPDX-License-Identifier: BSD-3-Clause
# Copyright 2026 NXP

CONF_FILE=/etc/kvm.conf
EP_CONFIGFS=/sys/kernel/config/pci_ep
FUNC_DIR=${EP_CONFIGFS}/functions/pci_epf_imx9_vga/func3
CTRL_DIR=${EP_CONFIGFS}/controllers/4c380000.pcie-ep
MODULE_PARAMS=/sys/module/pci_epf_imx9_vga/parameters
PARAMS_SET_FLAG=/run/pci_epf_imx9_vga_params_set
FIRMWARE_DIR=/usr/lib/firmware
KVM_ROM_DIR=/etc/kvm

# ------------------------------------------------------------------ #
# Set module parameters once per boot                                #
# ------------------------------------------------------------------ #

if [ ! -f "$PARAMS_SET_FLAG" ]; then

	KVM_MODE="pcie_video_usb_hid"
	DISPLAY_RESOLUTION="1080p"
	OPTION_ROM_VID="nxp-vid"

	if [ -f "$CONF_FILE" ]; then
		. "$CONF_FILE"
		[ -n "$kvm_mode" ]           && KVM_MODE="$kvm_mode"
		[ -n "$display_resolution" ] && DISPLAY_RESOLUTION="$display_resolution"
		[ -n "$option_rom_vid" ]     && OPTION_ROM_VID="$option_rom_vid"
	else
		echo "Warning: $CONF_FILE not found, using defaults"
	fi

	if [ -d "$MODULE_PARAMS" ]; then
		echo "$KVM_MODE"           > ${MODULE_PARAMS}/kvm_mode
		echo "$DISPLAY_RESOLUTION" > ${MODULE_PARAMS}/display_resolution
		echo "Module params set:"
		echo "  kvm_mode           = $(cat ${MODULE_PARAMS}/kvm_mode)"
		echo "  display_resolution = $(cat ${MODULE_PARAMS}/display_resolution)"
		# Mark as done — subsequent watch iterations skip this block
		touch "$PARAMS_SET_FLAG"
	else
		echo "Warning: $MODULE_PARAMS not found — module not loaded yet"
	fi

	# ------------------------------------------------------------------ #
	# Install Option ROM based on option_rom_vid selection               #
	# ------------------------------------------------------------------ #

	ROM_SRC_DIR="${KVM_ROM_DIR}/${OPTION_ROM_VID}"

	# Validate VID selection
	if [ "$OPTION_ROM_VID" != "nxp-vid" ] && [ "$OPTION_ROM_VID" != "non-nxp-vid" ]; then
		echo "Error: Invalid option_rom_vid '${OPTION_ROM_VID}' in $CONF_FILE"
		echo "       Valid values: nxp-vid, non-nxp-vid"
		exit 1
	fi

	# Validate source ROM directory exists
	if [ ! -d "$ROM_SRC_DIR" ]; then
		echo "Error: Option ROM source directory not found: $ROM_SRC_DIR"
		exit 1
	fi

	echo "Option ROM VID selected: ${OPTION_ROM_VID}"

	# Delete old Option ROMs from firmware directory first
	echo "Removing old Option ROMs from ${FIRMWARE_DIR}..."
	rm -f "${FIRMWARE_DIR}/OptionRom.rom"
	rm -f "${FIRMWARE_DIR}/OptionRom_pcie_kvm.rom"

	# Copy new Option ROMs from selected VID directory
	echo "Installing Option ROMs from ${ROM_SRC_DIR}..."
	cp "${ROM_SRC_DIR}/OptionRom.rom" "${FIRMWARE_DIR}/OptionRom.rom" || {
		echo "Error: failed to copy OptionRom.rom"
		exit 1
	}
	cp "${ROM_SRC_DIR}/OptionRom_pcie_kvm.rom" "${FIRMWARE_DIR}/OptionRom_pcie_kvm.rom" || {
		echo "Error: failed to copy OptionRom_pcie_kvm.rom"
		exit 1
	}

	echo "Option ROMs installed:"
	echo "  ${FIRMWARE_DIR}/OptionRom.rom          <- ${ROM_SRC_DIR}/OptionRom.rom"
	echo "  ${FIRMWARE_DIR}/OptionRom_pcie_kvm.rom <- ${ROM_SRC_DIR}/OptionRom_pcie_kvm.rom"

fi

# ------------------------------------------------------------------ #
# Configure PCIe EP function via configfs                            #
# ------------------------------------------------------------------ #

cd "$EP_CONFIGFS" || { echo "Error: configfs not mounted at $EP_CONFIGFS"; exit 1; }

if [ ! -d "$FUNC_DIR" ]; then
	mkdir -p functions/pci_epf_imx9_vga/func3 || {
		echo "Error: failed to create function directory"
		exit 1
	}
fi

# Set Vendor ID based on option_rom_vid:
#   non-nxp-vid -> 0x1002 (AMD, workaround for non supported NXP venderID)
#   nxp-vid     -> 0x1131 (NXP)
if [ "$OPTION_ROM_VID" = "nxp-vid" ]; then
    VENDOR_ID="0x1131"
elif [ "$OPTION_ROM_VID" = "non-nxp-vid" ]; then
    VENDOR_ID="0x1002"
else
    echo "None of both"
fi

echo "$VENDOR_ID" > functions/pci_epf_imx9_vga/func3/vendorid
echo 0x1234       > functions/pci_epf_imx9_vga/func3/deviceid

echo 0x03 > functions/pci_epf_imx9_vga/func3/baseclass_code
echo 0x00 > functions/pci_epf_imx9_vga/func3/subclass_code
echo 0x00 > functions/pci_epf_imx9_vga/func3/progif_code

echo "ConfigFS Registry Populated:"
echo "  vendorid         = $(cat functions/pci_epf_imx9_vga/func3/vendorid)"
echo "  deviceid         = $(cat functions/pci_epf_imx9_vga/func3/deviceid)"
echo "  baseclass_code   = $(cat functions/pci_epf_imx9_vga/func3/baseclass_code)"

echo 16 > functions/pci_epf_imx9_vga/func3/msi_interrupts
echo 8  > functions/pci_epf_imx9_vga/func3/msix_interrupts

if [ ! -L "${CTRL_DIR}/func3" ]; then
	ln -s functions/pci_epf_imx9_vga/func3/ controllers/4c380000.pcie-ep/ || {
		echo "Error: failed to link function to controller"
		exit 1
	}
	echo "Function linked to controller successfully"
fi

echo 1 > ${CTRL_DIR}/start

echo "setup_pcie_ep.sh completed"
exit 0

