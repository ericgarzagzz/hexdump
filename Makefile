SDK       := $(shell xcrun --sdk macosx --show-sdk-path)
ARCH      := arm64
TARGET    := arm64-apple-macos13

SRC_DIR   := src
BUILD_DIR := build
BIN       := $(BUILD_DIR)/hexdump
BIN_ARGS  := src/main.s

SRCS      := $(wildcard $(SRC_DIR)/*.s)
OBJS      := $(patsubst $(SRC_DIR)/%.s,$(BUILD_DIR)/%.o,$(SRCS))

AS        := clang
LD        := ld

ASFLAGS   := -arch $(ARCH) -target $(TARGET) -O0 -g -c
LDFLAGS   := -arch $(ARCH) -syslibroot $(SDK) -lSystem -e _start

.SUFFIXES:
.PHONY: all clean run info

all: $(BIN)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/%.o: $(SRC_DIR)/%.s | $(BUILD_DIR)
	$(AS) $(ASFLAGS) -o $@ $<

$(BIN): $(OBJS)
	$(LD) $(LDFLAGS) -o $@ $^
	dsymutil $@

run: $(BIN)
	$(BIN) $(BIN_ARGS)

clean:
	rm -rf $(BUILD_DIR)

info:
	@echo "SDK:    $(SDK)"
	@echo "ARCH:   $(ARCH)"
	@echo "TARGET: $(TARGET)"
	@echo "SRCS:   $(SRCS)"
	@echo "OBJS:   $(OBJS)"
	@echo "BIN:    $(BIN)"
