.method public final updateCutoutY(F)V
    .registers 6

    # hos4: the island is centred on the front camera (cutoutY = camera centre from SystemUI).
    # Lift it by Settings.System "hos_island_offset" dp (default 4, unset = 4; 0 = stock).
    const/4 v0, 0x0

    cmpl-float v0, p1, v0

    if-lez v0, :cond_set

    :try_start_0
    iget-object v0, p0, Lmiui/systemui/dynamicisland/data/repository/DynamicIslandSizeRepository;->context:Landroid/content/Context;

    invoke-virtual {v0}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;

    move-result-object v1

    const-string v2, "hos_island_offset"

    const/4 v3, 0x4

    invoke-static {v1, v2, v3}, Landroid/provider/Settings$System;->getInt(Landroid/content/ContentResolver;Ljava/lang/String;I)I

    move-result v1

    int-to-float v1, v1

    invoke-virtual {v0}, Landroid/content/Context;->getResources()Landroid/content/res/Resources;

    move-result-object v0

    invoke-virtual {v0}, Landroid/content/res/Resources;->getDisplayMetrics()Landroid/util/DisplayMetrics;

    move-result-object v0

    iget v0, v0, Landroid/util/DisplayMetrics;->density:F

    mul-float/2addr v1, v0

    sub-float/2addr p1, v1
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :cond_set

    :cond_set
    iget-object v0, p0, Lmiui/systemui/dynamicisland/data/repository/DynamicIslandSizeRepository;->_cutoutY:Lj1/E;

    invoke-static {p1}, Ljava/lang/Float;->valueOf(F)Ljava/lang/Float;

    move-result-object v1

    check-cast v0, Lj1/b0;

    invoke-virtual {v0, v1}, Lj1/b0;->i(Ljava/lang/Object;)V

    return-void
.end method
