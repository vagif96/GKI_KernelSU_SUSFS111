.class public Lmiui/systemui/PluginApplication;
.super Landroid/app/Application;
.source "SourceFile"

# interfaces
.implements Lmiui/systemui/PluginAppComponentFactory$ContextInitializer;


# instance fields
.field private mContextAvailableCallback:Lmiui/systemui/PluginAppComponentFactory$ContextAvailableCallback;


# direct methods
.method public constructor <init>()V
    .registers 1

    invoke-direct {p0}, Landroid/app/Application;-><init>()V

    return-void
.end method


# virtual methods
.method public onCreate()V
    .registers 8

    invoke-super {p0}, Landroid/app/Application;->onCreate()V

    :try_start_3
    new-instance v1, Lcom/android/systemui/miui/globalactions/PowerMenuRebootReceiver;

    invoke-direct {v1}, Lcom/android/systemui/miui/globalactions/PowerMenuRebootReceiver;-><init>()V

    new-instance v2, Landroid/content/IntentFilter;

    const-string v6, "miui.systemui.plugin.POWERMENU_REBOOT"

    invoke-direct {v2, v6}, Landroid/content/IntentFilter;-><init>(Ljava/lang/String;)V

    const-string v3, "android.permission.STATUS_BAR_SERVICE"

    const/4 v4, 0x0

    const/4 v5, 0x2

    move-object v0, p0

    invoke-virtual/range {v0 .. v5}, Landroid/content/Context;->registerReceiver(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;I)Landroid/content/Intent;
    :try_end_17
    .catch Ljava/lang/Throwable; {:try_start_3 .. :try_end_17} :catch_18

    goto :goto_19

    :catch_18
    move-exception v0

    :goto_19
    sget-object v0, Lsystemui/plugin/eventtracking/utils/EventsUtils;->INSTANCE:Lsystemui/plugin/eventtracking/utils/EventsUtils;

    invoke-virtual {v0, p0}, Lsystemui/plugin/eventtracking/utils/EventsUtils;->init(Landroid/content/Context;)V

    invoke-static {p0}, Lmiui/systemui/ui/MaterialModeRepository;->initManually(Landroid/content/Context;)V

    sget-object v0, Lmiui/systemui/util/WideFoldStateRepository;->INSTANCE:Lmiui/systemui/util/WideFoldStateRepository;

    invoke-static {}, Ljava/util/concurrent/Executors;->newSingleThreadExecutor()Ljava/util/concurrent/ExecutorService;

    move-result-object v1

    invoke-virtual {v0, p0, v1}, Lmiui/systemui/util/WideFoldStateRepository;->init(Landroid/content/Context;Ljava/util/concurrent/Executor;)V

    iget-object v0, p0, Lmiui/systemui/PluginApplication;->mContextAvailableCallback:Lmiui/systemui/PluginAppComponentFactory$ContextAvailableCallback;

    invoke-interface {v0, p0}, Lmiui/systemui/PluginAppComponentFactory$ContextAvailableCallback;->onContextAvailable(Landroid/content/Context;)V

    return-void
.end method

.method public setContextAvailableCallback(Lmiui/systemui/PluginAppComponentFactory$ContextAvailableCallback;)V
    .registers 2

    iput-object p1, p0, Lmiui/systemui/PluginApplication;->mContextAvailableCallback:Lmiui/systemui/PluginAppComponentFactory$ContextAvailableCallback;

    return-void
.end method
