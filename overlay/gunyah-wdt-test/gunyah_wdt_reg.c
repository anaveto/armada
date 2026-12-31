// SPDX-License-Identifier: GPL-2.0-only
/*
 * TEST ONLY: what Linux 13d0dc9cd5f7 does in qcom_scm, as a module for a kernel
 * without it: register the Gunyah watchdog when the hypervisor reports the
 * Gunyah UID or Qualcomm's own.
 */
#include <linux/arm-smccc.h>
#include <linux/err.h>
#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/uuid.h>

static struct platform_device *wdt;

static int __init gunyah_wdt_reg_init(void)
{
	static const uuid_t gunyah_uuid = UUID_INIT(0xc1d58fcd, 0xa453, 0x5fdb,
						    0x92, 0x65, 0xce, 0x36,
						    0x67, 0x3d, 0x5f, 0x14);
	static const uuid_t qc_hyp_uuid = UUID_INIT(0xbd54bd19, 0x1b57, 0x370b,
						    0x9b, 0x60, 0x6f, 0x94,
						    0xe6, 0x9d, 0x53, 0x54);
	bool gunyah = arm_smccc_hypervisor_has_uuid(&gunyah_uuid);
	bool qc = arm_smccc_hypervisor_has_uuid(&qc_hyp_uuid);
	struct arm_smccc_res res = {};

	arm_smccc_1_1_invoke(ARM_SMCCC_VENDOR_HYP_CALL_UID_FUNC_ID, &res);
	pr_info("hypervisor UID %08lx %08lx %08lx %08lx: Gunyah %d, Qualcomm %d\n",
		res.a0, res.a1, res.a2, res.a3, gunyah, qc);
	if (!gunyah && !qc)
		return -ENODEV;

	wdt = platform_device_register_simple("gunyah-wdt", -1, NULL, 0);
	return PTR_ERR_OR_ZERO(wdt);
}
module_init(gunyah_wdt_reg_init);

static void __exit gunyah_wdt_reg_exit(void)
{
	platform_device_unregister(wdt);
}
module_exit(gunyah_wdt_reg_exit);

MODULE_DESCRIPTION("TEST: register the Gunyah watchdog");
MODULE_LICENSE("GPL");
