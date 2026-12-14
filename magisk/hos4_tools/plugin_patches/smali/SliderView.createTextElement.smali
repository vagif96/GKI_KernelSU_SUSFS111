.method private createTextElement(Ljava/lang/String;IZ)Lcom/android/systemui/miui/globalactions/SliderView$TextElement;
    .registers 12

    new-instance v7, Landroid/widget/TextView;

    iget-object v0, p0, Lcom/android/systemui/miui/globalactions/SliderView;->mContext:Landroid/content/Context;

    invoke-direct {v7, v0}, Landroid/widget/TextView;-><init>(Landroid/content/Context;)V

    invoke-virtual {v7, p1}, Landroid/widget/TextView;->setText(Ljava/lang/CharSequence;)V

    iget-object v0, p0, Lcom/android/systemui/miui/globalactions/SliderView;->mContext:Landroid/content/Context;

    invoke-virtual {v0}, Landroid/content/Context;->getResources()Landroid/content/res/Resources;

    move-result-object v0

    sget v1, Lcom/android/systemui/miui/globalactions/R$color;->shutdown_text_color:I

    invoke-virtual {v0, v1}, Landroid/content/res/Resources;->getColor(I)I

    move-result v0

    invoke-virtual {v7, v0}, Landroid/widget/TextView;->setTextColor(I)V

    const/16 v0, 0x11

    invoke-virtual {v7, v0}, Landroid/widget/TextView;->setGravity(I)V

    const/4 v0, 0x0

    invoke-virtual {v7, v0}, Landroid/widget/TextView;->setAlpha(F)V

    const/4 v0, 0x1

    invoke-virtual {v7, v0}, Landroid/widget/TextView;->setFallbackLineSpacing(Z)V

    const-string v0, "mipro-medium"

    const/4 v1, 0x0

    invoke-static {v0, v1}, Landroid/graphics/Typeface;->create(Ljava/lang/String;I)Landroid/graphics/Typeface;

    move-result-object v0

    invoke-virtual {v7, v0}, Landroid/widget/TextView;->setTypeface(Landroid/graphics/Typeface;)V

    new-instance v0, Landroid/text/TextPaint;

    invoke-virtual {v7}, Landroid/widget/TextView;->getPaint()Landroid/text/TextPaint;

    move-result-object v1

    invoke-direct {v0, v1}, Landroid/text/TextPaint;-><init>(Landroid/graphics/Paint;)V

    invoke-virtual {v0}, Landroid/text/TextPaint;->getFontMetrics()Landroid/graphics/Paint$FontMetrics;

    move-result-object v1

    const-string v2, "\n"

    invoke-virtual {p1, v2}, Ljava/lang/String;->split(Ljava/lang/String;)[Ljava/lang/String;

    move-result-object v2

    array-length v5, v2

    const/4 v3, 0x0

    const/4 v4, 0x0

    :goto_46
    if-ge v4, v5, :cond_56

    aget-object v6, v2, v4

    invoke-virtual {v0, v6}, Landroid/text/TextPaint;->measureText(Ljava/lang/String;)F

    move-result v6

    cmpl-float p1, v6, v3

    if-lez p1, :cond_53

    move v3, v6

    :cond_53
    add-int/lit8 v4, v4, 0x1

    goto :goto_46

    :cond_56
    float-to-double v2, v3

    invoke-static {v2, v3}, Ljava/lang/Math;->ceil(D)D

    move-result-wide v2

    double-to-int v6, v2

    move v3, v6

    iget v0, v1, Landroid/graphics/Paint$FontMetrics;->bottom:F

    iget v1, v1, Landroid/graphics/Paint$FontMetrics;->top:F

    sub-float/2addr v0, v1

    float-to-double v0, v0

    invoke-static {v0, v1}, Ljava/lang/Math;->ceil(D)D

    move-result-wide v0

    double-to-int v4, v0

    mul-int/2addr v4, v5

    new-instance p1, Lcom/android/systemui/miui/globalactions/SliderView$TextElement;

    iget v0, p0, Lcom/android/systemui/miui/globalactions/SliderView;->mSliderWidth:I

    sub-int/2addr v0, v3

    div-int/lit8 v5, v0, 0x2

    move-object v0, p1

    move-object v1, p0

    move-object v2, v7

    move v6, p2

    invoke-direct/range {v0 .. v6}, Lcom/android/systemui/miui/globalactions/SliderView$TextElement;-><init>(Lcom/android/systemui/miui/globalactions/SliderView;Landroid/view/View;IIII)V

    iput-boolean p3, p1, Lcom/android/systemui/miui/globalactions/SliderView$TextElement;->adjustTop:Z

    new-instance p2, Landroid/widget/FrameLayout$LayoutParams;

    const/4 p3, -0x2

    invoke-direct {p2, p3, p3}, Landroid/widget/FrameLayout$LayoutParams;-><init>(II)V

    invoke-virtual {p0, v7, p2}, Landroid/widget/FrameLayout;->addView(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V

    return-object p1
.end method
