FROM registry.fedoraproject.org/fedora:42

# Kernel build deps; LLVM toolchain so compile_commands.json carries clang flags
# and ARCH=x86_64 can be cross-built on the arm64 VM without a GCC cross toolchain.
RUN dnf -y install --setopt=install_weak_deps=False \
        make bc bison flex perl python3 git which diffutils findutils hostname \
        tar xz zstd cpio kmod rsync dwarves openssl openssl-devel \
        elfutils-libelf-devel ncurses-devel \
        clang lld llvm \
    && dnf clean all
