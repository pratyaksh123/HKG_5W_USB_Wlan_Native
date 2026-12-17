// SPDX-License-Identifier: GPL-2.0
/* Android 4.4 loads bcmdhd on demand. The USB driver owns the actual netdev. */
#include <linux/module.h>
#include <linux/netdevice.h>
#include <net/net_namespace.h>

extern int hkg_is_usb_wifi(struct net_device *dev);

static int __init hkg_init(void)
{
    struct net_device *dev = dev_get_by_name(&init_net, "wlan0");
    int ready;

    if (!dev)
        return -ENODEV;
    ready = hkg_is_usb_wifi(dev);
    dev_put(dev);
    return ready ? 0 : -ENODEV;
}

static void __exit hkg_exit(void) {}

module_init(hkg_init);
module_exit(hkg_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("HKG USB Wi-Fi readiness check for the Android Wi-Fi HAL");
