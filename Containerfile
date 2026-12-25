# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Base Image
FROM quay.io/fedora-ostree-desktops/kinoite:45
## Other possible base images include:
# FROM ghcr.io/ublue-os/bazzite:testing
# FROM ghcr.io/ublue-os/aurora:stable
# FROM ghcr.io/ublue-os/bluefin-nvidia-open:stable
# 
# ... and so on, here are more base images
# Universal Blue Images: https://github.com/orgs/ublue-os/packages
# Fedora base image: quay.io/fedora/fedora-bootc:44
# CentOS base images: quay.io/centos-bootc/centos-bootc:stream10

### [IM]MUTABLE /opt
## Some bootable images, like Fedora, have /opt symlinked to /var/opt, in order to
## make it mutable/writable for users. However, some packages write files to this directory,
## thus its contents might be wiped out when bootc deploys an image, making it troublesome for
## some packages. Eg, google-chrome, docker-desktop.
##
## Uncomment the following line if one desires to make /opt immutable and be able to be used
## by the package manager.

# RUN rm /opt && mkdir /opt

### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh && \
rm -rf /run/dnf /var/lib/dnf/repos /var/lib/rpm-state /run/selinux-policy /var/lib/pcp && \
    find /boot -mindepth 1 -delete
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
dnf5 install -y  \
      /ctx/*.rpm \
      kile okular dkms
RUN KERNEL_VERSION=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel | head -n 1) && \
dnf5  install -y kernel-devel-${KERNEL_VERSION} && \
dkms autoinstall -k ${KERNEL_VERSION} && \
depmod -a ${KERNEL_VERSION}
RUN dnf5 clean all && \
    rm -rf /run/dnf /var/lib/dnf/repos /var/lib/rpm-state /run/selinux-policy /var/lib/pcp /tmp/* \
    /var/cache/* /var/log/* /var/lib/dnf/*

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
