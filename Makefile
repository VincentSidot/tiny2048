.PHONY: all build run clean

BUILD_DIR := build

STAGE1_SRC := src/stage1.s

STAGE1_BIN := $(BUILD_DIR)/stage1.bin
BOOT_BIN := $(BUILD_DIR)/boot.bin

FASM := ./utils/fasm.sh

all: build

build: $(BOOT_BIN)

$(STAGE1_BIN): $(STAGE1_SRC)
	@mkdir -p $(BUILD_DIR)
	@echo "Assembling stage 1..."
	$(FASM) "$(abspath $(STAGE1_SRC))" "$(abspath $@)"

$(BOOT_BIN): $(STAGE1_BIN)
	@echo "Creating bootable image..."
	cp "$(STAGE1_BIN)" "$@"
	@printf 'Built %s\n' "$@"

run: $(BOOT_BIN)
	qemu-system-i386 -drive format=raw,file="$(abspath $(BOOT_BIN))"

cli: $(BOOT_BIN)
	qemu-system-i386 -drive format=raw,file="$(abspath $(BOOT_BIN))" -nographic

clean:
	rm -rf $(BUILD_DIR)
