#! /usr/bin/bash

set -x

WORKDIR=`pwd`
BUILDDIR="build-temp"
DATADIR="data"
ROOTFSDIR="rootfs"

function get_busybox {
    if [ ! -d "$WORKDIR/$DATADIR" ]; then
	mkdir -p $WORKDIR/$DATADIR
    fi

    if [ ! -f "$WORKDIR/$DATADIR/busybox-1.37.0.tar.bz2" ]; then
	cd $WORKDIR/$DATADIR
	wget https://busybox.net/downloads/busybox-1.37.0.tar.bz2
    fi
}

function extract_and_compile_busybox {
    if [ ! -d "$WORKDIR/$BUILDDIR" ]; then
	mkdir -p $WORKDIR/$BUILDDIR
    fi
    cd $WORKDIR/$BUILDDIR

    if ! tar jxvf $WORKDIR/$DATADIR/busybox-1.37.0.tar.bz2; then
	echo "failed to extract busybox"
	exit 69
    fi

    cd $WORKDIR/$BUILDDIR/busybox-1.37.0
    make defconfig
    sed -i '/^CONFIG_TC=/d' .config
    sed -i '/^CONFIG_FEATURE_TC_INGRESS=/d' .config
    yes "n" | make oldconfig > /dev/null 2>&1 || true
    if ! make; then
	echo "failed to compile busybox"
	exit 70
    fi

    if ! make install; then
	echo "failed to install busybox"
	exit 71
    fi
}

function generate_rootfs {
    if [ -d "$WORKDIR/$ROOTFSDIR" ]; then
	rm -rf $WORKDIR/$ROOTFSDIR
    fi

    mkdir $WORKDIR/$ROOTFSDIR
    cp -r $WORKDIR/$BUILDDIR/busybox-1.37.0/_install/* $WORKDIR/$ROOTFSDIR/
    cd $WORKDIR/$ROOTFSDIR
    rm linuxrc
    touch init
    echo -e "#! /bin/sh\nmount -t proc none /proc\nmount -t sysfs none /sys\nmount -t debugfs none /sys/kernel/debug\nmount -t tmpfs none /var\nmount -t devtmpfs none /dev\nexec /sbin/init" > init
    chmod a+x init
    mkdir dev etc lib lib64 proc sys var
    mkdir -p etc/init.d usr/lib usr/lib64
    touch etc/init.d/rcS
    echo -e "#! /bin/sh\n/sbin/mdev -s" > etc/init.d/rcS
    chmod a+x etc/init.d/rcS
    cp /usr/lib/libm.so.6 usr/lib/libm.so.6
    cp /usr/lib/libresolv.so.2 usr/lib/libresolv.so.2
    cp /usr/lib/libc.so.6 usr/lib/libc.so.6
    cp /usr/lib64/ld-linux-x86-64.so.2 usr/lib64/ld-linux-x86-64.so.2
    cp /lib/libm.so.6 lib/libm.so.6
    cp /lib/libresolv.so.2 lib/libresolv.so.2
    cp /lib/libc.so.6 lib/libc.so.6
    cp /lib64/ld-linux-x86-64.so.2 lib64/ld-linux-x86-64.so.2
    find . -print0 | cpio --null -ov --format=newc | gzip -9 > $WORKDIR/$DATADIR/initramfs.cpio.gz
}

if get_busybox; then
    if extract_and_compile_busybox; then
	if ! generate_rootfs; then
	    echo "failed to generate rootfs"
	    exit 72
	fi
    else
	echo "failed to compile busybox"
	exit 73
    fi
else
    echo "failed to get busybox"
    exit 74
fi

cd $WORKDIR
