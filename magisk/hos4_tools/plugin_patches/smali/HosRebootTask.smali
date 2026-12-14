.class public Lcom/android/systemui/miui/globalactions/HosRebootTask;
.super Ljava/lang/Object;
.source "HosRebootTask.java"

# interfaces
.implements Ljava/lang/Runnable;


# instance fields
.field private final ctx:Landroid/content/Context;

.field private final intent:Landroid/content/Intent;


# direct methods
.method public constructor <init>(Landroid/content/Context;Landroid/content/Intent;)V
    .registers 3

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->ctx:Landroid/content/Context;

    iput-object p2, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->intent:Landroid/content/Intent;

    return-void
.end method

.method private static nap(J)V
    .registers 2

    :try_start_0
    invoke-static {p0, p1}, Ljava/lang/Thread;->sleep(J)V
    :try_end_3
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_3} :catch_3

    :catch_3
    return-void
.end method

.method private send()V
    .registers 4

    :try_start_0
    iget-object v0, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->ctx:Landroid/content/Context;

    iget-object v1, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->intent:Landroid/content/Intent;

    invoke-virtual {v0, v1}, Landroid/content/Context;->sendBroadcast(Landroid/content/Intent;)V

    const-string v0, "PowerMenu"

    const-string v1, "hos: reboot broadcast sent"

    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_end_e
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_e} :catch_e

    :catch_e
    return-void
.end method


# virtual methods
.method public run()V
    .registers 6

    const-string v4, "PowerMenu"

    const/4 v0, 0x0

    :try_start_3
    iget-object v1, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->ctx:Landroid/content/Context;

    invoke-virtual {v1}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v1

    const-string v2, "miui.systemui.plugin.provider.bugreport"

    invoke-virtual {v1, v2}, Landroid/content/ContentResolver;->acquireUnstableContentProviderClient(Ljava/lang/String;)Landroid/content/ContentProviderClient;

    move-result-object v0

    const-string v1, "hos: provider wake done"

    invoke-static {v4, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_end_14
    .catch Ljava/lang/Throwable; {:try_start_3 .. :try_end_14} :catch_15

    goto :goto_1b

    :catch_15
    move-exception v1

    const-string v2, "hos: provider wake failed"

    invoke-static {v4, v2, v1}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    :goto_1b
    :try_start_1b
    new-instance v1, Landroid/content/Intent;

    const-string v2, "hos.powermenu.WAKE"

    invoke-direct {v1, v2}, Landroid/content/Intent;-><init>(Ljava/lang/String;)V

    const-string v2, "miui.systemui.plugin"

    const-string v3, "androidx.profileinstaller.ProfileInstallReceiver"

    invoke-virtual {v1, v2, v3}, Landroid/content/Intent;->setClassName(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;

    const v2, 0x10000020

    invoke-virtual {v1, v2}, Landroid/content/Intent;->addFlags(I)Landroid/content/Intent;

    iget-object v2, p0, Lcom/android/systemui/miui/globalactions/HosRebootTask;->ctx:Landroid/content/Context;

    invoke-virtual {v2, v1}, Landroid/content/Context;->sendBroadcast(Landroid/content/Intent;)V

    const-string v1, "hos: receiver wake sent"

    invoke-static {v4, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_end_39
    .catch Ljava/lang/Throwable; {:try_start_1b .. :try_end_39} :catch_3a

    goto :goto_40

    :catch_3a
    move-exception v1

    const-string v2, "hos: receiver wake failed"

    invoke-static {v4, v2, v1}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    :goto_40
    invoke-direct {p0}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->send()V

    const-wide/16 v1, 0x258

    invoke-static {v1, v2}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->nap(J)V

    invoke-direct {p0}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->send()V

    const-wide/16 v1, 0x5dc

    invoke-static {v1, v2}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->nap(J)V

    invoke-direct {p0}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->send()V

    const-wide/16 v1, 0x9c4

    invoke-static {v1, v2}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->nap(J)V

    invoke-direct {p0}, Lcom/android/systemui/miui/globalactions/HosRebootTask;->send()V

    if-eqz v0, :cond_60

    :try_start_5d
    invoke-virtual {v0}, Landroid/content/ContentProviderClient;->close()V
    :try_end_60
    .catch Ljava/lang/Throwable; {:try_start_5d .. :try_end_60} :catch_60

    :catch_60
    :cond_60
    return-void
.end method
