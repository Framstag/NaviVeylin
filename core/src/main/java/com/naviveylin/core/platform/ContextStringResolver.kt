package com.naviveylin.core.platform

import android.content.Context
import com.naviveylin.core.guidance.StringResolver

/** [StringResolver] backed by [Context.getString]. */
fun Context.stringResolver(): StringResolver =
    StringResolver { resId, args -> getString(resId, *args) }