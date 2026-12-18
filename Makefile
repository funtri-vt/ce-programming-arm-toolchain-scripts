SHELL := /usr/bin/env bash

.PHONY: all bootstrap sysroot binutils tools llvm package \
        clean clean-sysroot clean-binutils clean-tools clean-llvm

all: sysroot binutils tools llvm package

bootstrap:
	./scripts/00-bootstrap.sh

sysroot:
	./scripts/01-build-sysroot.sh

binutils:
	./scripts/02-build-binutils.sh

tools:
	./scripts/03-build-tools.sh

llvm:
	./scripts/04-build-llvm.sh

package:
	./scripts/05-package.sh

clean-sysroot:
	rm -rf dist/CEdev/include dist/CEdev/lib dist/CEdev/meta

clean-binutils:
	rm -rf build/binutils-arm64 dist/CEdev/bin/z80-none-elf-* dist/CEdev/z80-none-elf

clean-tools:
	rm -rf build/toolchain-arm64 build/wrappers-arm64 \
	       dist/CEdev/bin/cedev-obj dist/CEdev/bin/convbin \
	       dist/CEdev/bin/convimg dist/CEdev/bin/convfont \
	       dist/CEdev/bin/cedev-config

clean-llvm:
	rm -rf build/llvm-native build/llvm-arm64 \
	       dist/CEdev/bin/ez80-clang dist/CEdev/bin/ez80-link

clean:
	rm -rf build dist