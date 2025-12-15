#! /usr/bin/bash

$QEMU_BIN -s \
	  -kernel $KERNEL_IMG \
	  -initrd $INITRD_PATH \
	  -nographic \
	  -append "console=ttyS0"
