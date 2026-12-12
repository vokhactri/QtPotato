# Arch Linux with QtPotato's build dependencies, so CI skips the pacman step.
# Built and pushed by .github/workflows/ci-image.yml.
FROM archlinux:latest
COPY mirrorlist /etc/pacman.d/mirrorlist
RUN pacman -Syu --noconfirm --needed git nodejs base-devel cmake ninja ccache extra-cmake-modules \
        qt6-base qt6-declarative kirigami ki18n kcoreaddons kcrash kconfig \
        mpvqt qcoro qtkeychain-qt6 ffmpeg \
    && rm -rf /var/cache/pacman/pkg/*
