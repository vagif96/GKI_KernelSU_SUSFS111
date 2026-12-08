.class public Lcom/android/settings/device/DeviceBatteryInfo;
.super Ljava/lang/Object;
.source "DeviceBatteryInfo.java"


# direct methods
.method public constructor <init>()V
    .registers 1

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method private static readLong(Ljava/lang/String;)J
    .registers 6

    const-wide/16 v0, -0x1

    :try_start_2
    new-instance v2, Ljava/io/BufferedReader;

    new-instance v3, Ljava/io/FileReader;

    invoke-direct {v3, p0}, Ljava/io/FileReader;-><init>(Ljava/lang/String;)V

    invoke-direct {v2, v3}, Ljava/io/BufferedReader;-><init>(Ljava/io/Reader;)V

    invoke-virtual {v2}, Ljava/io/BufferedReader;->readLine()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v2}, Ljava/io/BufferedReader;->close()V

    if-eqz v3, :cond_1d

    invoke-virtual {v3}, Ljava/lang/String;->trim()Ljava/lang/String;

    move-result-object v3

    invoke-static {v3}, Ljava/lang/Long;->parseLong(Ljava/lang/String;)J

    move-result-wide v0
    :try_end_1d
    .catch Ljava/lang/Throwable; {:try_start_2 .. :try_end_1d} :catch_1d

    :catch_1d
    :cond_1d
    return-wide v0
.end method

.method private static toMah(J)J
    .registers 6

    const-wide/32 v0, 0x186a0

    cmp-long v2, p0, v0

    if-ltz v2, :cond_a

    const-wide/16 v0, 0x3e8

    div-long/2addr p0, v0

    :cond_a
    return-wide p0
.end method

.method public static value(Landroid/content/Context;)Ljava/lang/String;
    .registers 9

    const-string v0, "/sys/class/power_supply/battery/charge_full"

    invoke-static {v0}, Lcom/android/settings/device/DeviceBatteryInfo;->readLong(Ljava/lang/String;)J

    move-result-wide v0

    const-wide/16 v2, 0x0

    cmp-long v4, v0, v2

    if-gtz v4, :cond_e

    const/4 v0, 0x0

    return-object v0

    :cond_e
    invoke-static {v0, v1}, Lcom/android/settings/device/DeviceBatteryInfo;->toMah(J)J

    move-result-wide v0

    const-string v2, "/sys/class/power_supply/battery/charge_full_design"

    invoke-static {v2}, Lcom/android/settings/device/DeviceBatteryInfo;->readLong(Ljava/lang/String;)J

    move-result-wide v2

    invoke-static {v2, v3}, Lcom/android/settings/device/DeviceBatteryInfo;->toMah(J)J

    move-result-wide v2

    new-instance v4, Ljava/lang/StringBuilder;

    invoke-direct {v4}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v4, v0, v1}, Ljava/lang/StringBuilder;->append(J)Ljava/lang/StringBuilder;

    const-string v5, " mAh"

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    const-wide/16 v5, 0x0

    cmp-long v7, v2, v5

    if-lez v7, :cond_45

    const-wide/16 v5, 0x64

    mul-long/2addr v0, v5

    const-wide/16 v5, 0x2

    div-long v5, v2, v5

    add-long/2addr v0, v5

    div-long/2addr v0, v2

    const-string v5, " ("

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v4, v0, v1}, Ljava/lang/StringBuilder;->append(J)Ljava/lang/StringBuilder;

    const-string v5, "%)"

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    :cond_45
    invoke-virtual {v4}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    return-object v0
.end method
