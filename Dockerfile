FROM alpine:3.19

RUN apk update && \
    apk add --no-cache \
    bash \
    wget \
    curl \
    xorriso \
    squashfs-tools \
    syslinux \
    mtools \
    dosfstools \
    grub-efi

WORKDIR /build
COPY . /build

ENTRYPOINT ["bash", "/build/build.sh"]
