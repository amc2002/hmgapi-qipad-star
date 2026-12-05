# Our two methods for com/android/buttonsettings/CustomButtonSettingSWRC (the steering wheel star screen of
# ButtonSettings), appended to the class by apply_patch.py. This file is our own code; no stock code is kept in
# this repository.
#
# Title id 0x51690001 is made up on purpose, outside the app's 0x7f resource range: porter rewrites and checks
# every 0x7f...... value against the stock apk's resource ids and fails the port on one the apk does not have.
# The stock code only looks the id up in mMenuList (getShortCut, getSummaryRsc, getSummaryImg), never in the
# resources, so the made-up id is safe there. Summary 0x7f0a000d and icon 0x7f020038 are None's (getNoneItem).

# Called in onCreate, after the menu list is filled and before initUI: our item, built like getNoneItem's.
.method private addQiPadItem()V
    .registers 6

    new-instance v0, Lcom/android/buttonsettings/customviews/CustomItem;
    const v1, 0x51690001
    const v2, 0x7f0a000d
    const v3, 0x7f020038
    const-string v4, "qipad.star.toggle"
    invoke-direct {v0, v1, v2, v3, v4}, Lcom/android/buttonsettings/customviews/CustomItem;-><init>(IIILjava/lang/String;)V

    iget-object v1, p0, Lcom/android/buttonsettings/CustomButtonSettingSWRC;->mMenuList:Ljava/util/ArrayList;
    if-eqz v1, :done
    invoke-virtual {v1, v0}, Ljava/util/ArrayList;->add(Ljava/lang/Object;)Z

    :done
    return-void
.end method

# Called in initList after the stock rows, with the number of rows so far (initList's "isAdd"); returns the new
# number. Adds the "Qi pad on/off" row the way getListItem builds a row, ticked when the saved key is ours, and
# records our title id at the row's index, as the stock loop does. The stock chain skips our item (unknown title
# id), so mCustomKeyTitleList, sized to mMenuList, always has a free slot for it.
.method private addQiPadRow(I)I
    .registers 8

    iget-object v0, p0, Lcom/android/buttonsettings/CustomButtonSettingSWRC;->mCustomKeyTitleList:[I
    if-eqz v0, :skip
    if-ltz p1, :skip
    array-length v1, v0
    if-lt p1, v1, :room

    :skip
    return p1

    :room
    const v1, 0x51690001
    aput v1, v0, p1

    const-string v0, "qipad.star.toggle"
    sget-object v1, Lcom/android/buttonsettings/CustomButtonSettingSWRC;->mKeycode:Ljava/lang/String;
    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v2

    const-string v1, "Qi pad on/off"

    invoke-static {}, Lcom/android/buttonsettings/util/Utils;->usedStep25()Z
    move-result v3
    if-eqz v3, :plain
    invoke-static {}, Lcom/android/buttonsettings/util/Utils;->isUnifiedMenu()Z
    move-result v3
    if-nez v3, :plain

    # the two-line row; getListItem passes getSummary(None's summary, true), which is null
    new-instance v4, Lcom/android/buttonsettings/util/IconTextItem;
    const/16 v3, 0x12
    const/4 v5, 0x0
    invoke-direct {v4, v3, v1, v5, v2}, Lcom/android/buttonsettings/util/IconTextItem;-><init>(ILjava/lang/String;Ljava/lang/String;Z)V
    goto :add

    :plain
    new-instance v4, Lcom/android/buttonsettings/util/IconTextItem;
    const/4 v3, 0x2
    invoke-direct {v4, v3, v1, v2}, Lcom/android/buttonsettings/util/IconTextItem;-><init>(ILjava/lang/String;Z)V

    :add
    iget-object v3, p0, Lcom/android/buttonsettings/CustomButtonSettingSWRC;->mCurList:Ljava/util/List;
    if-eqz v3, :skip
    invoke-interface {v3, v4}, Ljava/util/List;->add(Ljava/lang/Object;)Z
    add-int/lit8 p1, p1, 0x1
    return p1
.end method
