/******************************************************************************
 * Copyright (C) 2023 Advanced Micro Devices, Inc. All Rights Reserved.
 * SPDX-License-Identifier: MIT
 ******************************************************************************/
/*
 * helloworld.c: simple test application
 *
 * This application configures UART 16550 to baud rate 9600.
 * PS7 UART (Zynq) is not initialized by this application, since
 * bootrom/bsp configures it to baud rate 115200
 *
 * ------------------------------------------------
 * | UART TYPE   BAUD RATE                        |
 * ------------------------------------------------
 *   uartns550   9600
 *   uartlite    Configurable only in HW design
 *   ps7_uart    115200 (configured by bootrom/bsp)
 */

#include "platform.h"
#include "sleep.h"
#include "xil_printf.h"

int main(void)
{
    unsigned int count = 0;

    init_platform();

    xil_printf("ZYNQ7010 ARM Start!\r\n");

    while (1)
    {
        xil_printf("Hello World! count = %u\r\n", count++);
        sleep(1);
    }

    return 0;
}
