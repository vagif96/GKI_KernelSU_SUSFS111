.method private doReboot(I)V
    .registers 6

    const-string v0, "PowerMenu"

    invoke-static {p1}, Ljava/lang/String;->valueOf(I)Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I

    if-nez p1, :cond_12

    iget-object v0, p0, Lcom/android/systemui/miui/globalactions/MiuiGlobalActionsDialog;->mWindowManagerFuncs:Lcom/android/systemui/plugins/GlobalActions$GlobalActionsManager;

    const/4 v1, 0x0

    :try_start_e
    invoke-interface {v0, v1}, Lcom/android/systemui/plugins/GlobalActions$GlobalActionsManager;->reboot(Z)V
    :try_end_11
    .catch Ljava/lang/Throwable; {:try_start_e .. :try_end_11} :catch_11

    :catch_11
    return-void

    :cond_12
    const/4 v0, 0x3

    if-ne p1, v0, :cond_18

    const-string v0, "bootloader"

    goto :goto_1a

    :cond_18
    const-string v0, "recovery"

    :goto_1a
    new-instance v1, Landroid/content/Intent;

    const-string v2, "miui.systemui.plugin.POWERMENU_REBOOT"

    invoke-direct {v1, v2}, Landroid/content/Intent;-><init>(Ljava/lang/String;)V

    const-string v2, "miui.systemui.plugin"

    invoke-virtual {v1, v2}, Landroid/content/Intent;->setPackage(Ljava/lang/String;)Landroid/content/Intent;

    const-string v2, "reason"

    invoke-virtual {v1, v2, v0}, Landroid/content/Intent;->putExtra(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;

    const v2, 0x10000020

    invoke-virtual {v1, v2}, Landroid/content/Intent;->addFlags(I)Landroid/content/Intent;

    iget-object v2, p0, Lcom/android/systemui/miui/globalactions/MiuiGlobalActionsDialog;->mSysUIContext:Landroid/content/Context;

    if-nez v2, :cond_37

    iget-object v2, p0, Lcom/android/systemui/miui/globalactions/MiuiGlobalActionsDialog;->mContext:Landroid/content/Context;

    :cond_37
    new-instance v3, Lcom/android/systemui/miui/globalactions/HosRebootTask;

    invoke-direct {v3, v2, v1}, Lcom/android/systemui/miui/globalactions/HosRebootTask;-><init>(Landroid/content/Context;Landroid/content/Intent;)V

    new-instance v2, Ljava/lang/Thread;

    invoke-direct {v2, v3}, Ljava/lang/Thread;-><init>(Ljava/lang/Runnable;)V

    invoke-virtual {v2}, Ljava/lang/Thread;->start()V

    return-void
.end method

